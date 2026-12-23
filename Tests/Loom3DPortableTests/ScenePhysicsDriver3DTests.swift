@testable import Loom3D
import LoomCompiler
@testable import LoomCore
import LoomModelPayload
import LoomSIMD
import XCTest

final class ScenePhysicsDriver3DTests: XCTestCase {
    private final class Stage {
        let runtime: LoomRuntime
        let driver: SceneDriver3D
        private(set) var events: [String] = []
        private var container: Element?

        init(_ source: String, trust: LoomTrust = .app, isMain: Bool = true, resolver: ((String) -> Model3DAsset?)? = nil) throws {
            let document = try LoomCompiler.compile(source)
            runtime = LoomRuntime(document: document, trust: trust)
            var report: (String, [Value]) -> Void = { _, _ in }
            var refresh: () -> Void = {}
            driver = SceneDriver3D(trust: trust, document: document, isMain: isMain, handle: { report($0, $1) }, refresh: { refresh() })
            if let resolver { driver.scene.modelResolver = { name, _ in resolver(name) } }
            report = { [unowned self] name, args in
                events.append(([name] + args.map(\.text)).joined(separator: " "))
                _ = runtime.handle(name, args)
            }
            refresh = { [unowned self] in if runtime.hasPendingChanges { sync() } }
            sync()
            driver.simulation.physics?.world.watchdog.enabled = false
        }

        func sync() {
            _ = runtime.flush()
            if runtime.root.kind == .scene3D { container = runtime.root }
            runtime.root.forEachDescendant { if $0.kind == .scene3D { self.container = $0 } }
            container?.frame = CGRect(x: 0, y: 0, width: 100, height: 100)
            if let container { driver.sync(container) }
        }

        func set(_ name: String, _ value: Value) {
            runtime.set(name, value)
            sync()
        }

        func draw() -> Bool { driver.draw(width: 100, height: 100) }

        func run(_ seconds: Double, rate: Double = 60) {
            for _ in 0..<Int((seconds * rate).rounded()) where driver.wantsClock { driver.advance(1 / rate) }
        }

        func perform(_ name: String, _ args: Value...) { driver.perform("g3d." + name, args) }

        func query(_ name: String, _ args: Value...) -> Value { driver.query("g3d." + name, args) }

        func position(_ id: String) -> F3 {
            let list = query("position", .string(id)).asList ?? []
            return F3(list.compactMap(\.asDouble).map(Float.init))
        }

        func count(_ name: String) -> Int { events.count { $0 == name || $0.hasPrefix(name + " ") } }
    }

    private func scene(_ nodes: String, _ arguments: String = "", handlers: String = "") -> String {
        """
        \(handlers)
        Scene3D(camera: .ortho(size: 10, position: [0, 0, 20], target: [0, 0, 0]), background: "#0000ff"\(arguments)) {
            \(nodes)
        }.frame(width: 100, height: 100)
        """
    }

    private let floor = "Mesh(.box).size([20, 1, 20]).position([0, -3, 0]).body3d(.static).id(\"floor\")"
    private let box = "Mesh(.box).material(.unlit(\"#ff0000\")).position([0, 2, 0]).body3d(.dynamic).id(\"box\")"

    func testABodyFallsReportsItsLandingAndRestsWithoutFrames() throws {
        let stage = try Stage(scene(floor + "\n" + box, handlers: "on collide3d(a, b, speed) {}\non settle3d() {}"))
        XCTAssertTrue(stage.draw())
        XCTAssertTrue(stage.driver.wantsClock)
        stage.run(0.5)
        XCTAssertEqual(stage.position("box").y, 2 - 0.5 * 9.81 * 0.25, accuracy: 0.1)
        XCTAssertTrue(stage.draw())
        stage.run(5)
        XCTAssertFalse(stage.driver.wantsClock)
        XCTAssertEqual(stage.position("box").y, -2, accuracy: 0.02)
        XCTAssertEqual(stage.count("collide3d"), 1)
        XCTAssertEqual(stage.events.last, "settle3d")
        XCTAssertEqual(stage.count("settle3d"), 1)
        XCTAssertTrue(stage.draw())
        let steps = stage.driver.simulation.physics?.stats.steps
        stage.sync()
        XCTAssertFalse(stage.draw())
        XCTAssertFalse(stage.driver.wantsClock)
        XCTAssertEqual(stage.driver.simulation.physics?.stats.steps, steps)
    }

    func testAPausedWorldHoldsStillAndGoesOn() throws {
        let stage = try Stage("state still = true\n" + scene(box, ", paused: still"))
        XCTAssertFalse(stage.driver.wantsClock)
        stage.driver.advance(0.1)
        XCTAssertEqual(stage.position("box").y, 2)
        stage.set("still", .bool(false))
        XCTAssertTrue(stage.driver.wantsClock)
        stage.run(0.5)
        XCTAssertLessThan(stage.position("box").y, 1.5)
    }

    func testASceneWithoutBodiesHasNoWorld() throws {
        let stage = try Stage(scene("Mesh(.box).id(\"box\")", ", gravity: [0, -5, 0], fields: [.wind(vector: [3, 0, 0])]"))
        XCTAssertNil(stage.driver.simulation.physics)
        XCTAssertFalse(stage.driver.wantsClock)
        stage.perform("push", .string("box"), .double(1), .double(0), .double(0))
        XCTAssertNil(stage.driver.simulation.physics)
        XCTAssertFalse(stage.driver.wantsClock)
        XCTAssertEqual(stage.query("velocity", .string("box")), .null)
        XCTAssertEqual(stage.query("contacts", .string("box")), .list([]))
    }

    func testSensorsContactsAndBreaksReachTheDocument() throws {
        let handlers = ["collide3d(a, b, speed)", "sensor3d(a, b)", "physicsContactBegin3d(a, b, impulse)", "physicsSensorEnter3d(a, b)", "physicsSensorExit3d(a, b)", "physicsBreak3d(id, kind, value)"]
            .map { "on \($0) {}" }.joined(separator: "\n")
        let gate = "Mesh(.box).size([4, 0.5, 4]).position([0, 0, 0]).body3d(.sensor).id(\"gate\")"
        let glass = "Mesh(.box).position([0, 2, 0]).body3d(.dynamic, breakImpulse: 0.5).id(\"box\")"
        let stage = try Stage(scene([floor, gate, glass].joined(separator: "\n"), handlers: handlers))
        stage.run(3)
        for name in ["sensor3d gate box", "physicsSensorEnter3d gate box", "physicsSensorExit3d gate box"] { XCTAssertEqual(stage.count(name), 1, name) }
        XCTAssertEqual(stage.count("collide3d"), 1)
        XCTAssertEqual(stage.count("physicsContactBegin3d"), 1)
        XCTAssertEqual(stage.count("physicsBreak3d box body"), 1)
        XCTAssertFalse(stage.driver.wantsClock)
    }

    func testActionsMoveBodiesAndQueriesReadThem() throws {
        let stage = try Stage(scene(floor + "\n" + box + "\nMesh(.box).position([5, 0, 0]).body3d(.static, layer: \"wall\").id(\"wall\")", ", gravity: [0, 0, 0]"))
        stage.run(2)
        XCTAssertFalse(stage.driver.wantsClock)
        stage.perform("setVelocity", .string("box"), .double(2), .double(0), .double(0))
        XCTAssertTrue(stage.driver.wantsClock)
        stage.run(0.5)
        XCTAssertEqual(stage.position("box").x, 1, accuracy: 0.05)
        XCTAssertEqual(stage.query("velocity", .string("box")).asList?.first?.asDouble ?? 0, 2, accuracy: 0.01)
        stage.perform("place", .string("box"), .double(-4), .double(1), .double(0))
        XCTAssertEqual(stage.query("body", .string("box")).asRecord?["position"], .list([.double(-4), .double(1), .double(0)]))
        stage.run(0.1)
        XCTAssertEqual(stage.position("box"), F3(-4, 1, 0))
        let hit = stage.query("raycast", .double(0), .double(0), .double(0), .double(10), .double(0), .double(0)).asRecord
        XCTAssertEqual(hit?["id"], .string("wall"))
        XCTAssertEqual(hit?["x"]?.asDouble ?? 0, 4.5, accuracy: 0.001)
        XCTAssertEqual(stage.query("overlap", .list([.double(-4), .double(1), .double(0)]), .double(1)), .list([.string("box")]))
        XCTAssertEqual(stage.query("overlap", .list([.double(5), .double(0), .double(0)]), .double(1), .list([.string("other")])), .list([]))
        _ = stage.draw()
        XCTAssertEqual(stage.query("pick", .double(10), .double(40)), .string("box"))
        stage.perform("gravity", .double(0), .double(-10), .double(0))
        stage.run(0.5)
        XCTAssertLessThan(stage.position("box").y, 0)
        stage.perform("reset")
        XCTAssertEqual(stage.position("box"), F3(0, 2, 0))
    }

    func testADocumentThatTurnsGravityWakesASleepingWorld() throws {
        let stage = try Stage("state g = 0\n" + scene(box, ", gravity: [0, g, 0]"))
        stage.run(2)
        XCTAssertFalse(stage.driver.wantsClock)
        stage.set("g", .int(-10))
        XCTAssertTrue(stage.driver.wantsClock)
        stage.run(0.5)
        XCTAssertLessThan(stage.position("box").y, 1.5)
    }

    func testTheFallTakesAsLongAtEveryFrameRate() throws {
        let cloth = "Mesh(.sphere).position([4, 2, 0]).body3d(.soft, linearDamping: 0).id(\"soft\")"
        func fall(_ rate: Double) throws -> (box: Float, soft: Float) {
            let stage = try Stage(scene(box + "\n" + cloth))
            stage.run(1, rate: rate)
            return (stage.position("box").y, stage.position("soft").y)
        }
        let smooth = try fall(60), slow = try fall(10)
        XCTAssertEqual(smooth.box, 2 - 9.81 / 2, accuracy: 0.2)
        XCTAssertEqual(slow.box, smooth.box, accuracy: 0.2)
        XCTAssertLessThan(smooth.soft, -1)
        XCTAssertEqual(slow.soft, smooth.soft, accuracy: 0.5)
    }

    func testAHeldBodyFollowsThePointerAndKeepsItsSpeed() throws {
        let nodes = "Mesh(.box).size(2).body3d(.dynamic, drag: true).id(\"box\")\nMesh(.box).position([0, 4, 0]).body3d(.dynamic).id(\"fixed\")"
        let stage = try Stage(scene(nodes, ", gravity: [0, 0, 0]"))
        _ = stage.draw()
        XCTAssertFalse(stage.driver.grabBody(at: CGPoint(x: 50, y: 10)))
        XCTAssertFalse(stage.driver.grabBody(at: CGPoint(x: 90, y: 90)))
        stage.run(2)
        XCTAssertFalse(stage.driver.wantsClock)
        XCTAssertTrue(stage.driver.grabBody(at: CGPoint(x: 50, y: 50)))
        XCTAssertTrue(stage.driver.wantsClock)
        stage.driver.dragBody(to: CGPoint(x: 80, y: 50))
        stage.run(0.2)
        XCTAssertGreaterThan(stage.position("box").x, 1)
        stage.driver.releaseBody()
        XCTAssertFalse(stage.driver.holdsBody)
        let released = stage.position("box").x
        stage.run(0.2)
        XCTAssertGreaterThan(stage.position("box").x, released + 0.3)
    }

    func testAPausedSceneGivesNoBodyToThePointer() throws {
        let stage = try Stage(scene("Mesh(.box).size(2).body3d(.dynamic, drag: true).id(\"box\")", ", paused: true"))
        _ = stage.draw()
        XCTAssertFalse(stage.driver.grabBody(at: CGPoint(x: 50, y: 50)))
    }

    func testFixedTicksAreTheSameAtEveryFrameRateAndMoveTheDocument() throws {
        let source = scene("Mesh(.box).position([x, 0, 0]).body3d(.kinematic).id(\"cart\")", ", tickHz: 30", handlers: "state x = 0.0\non fixedTick(dt) { x = x + dt }")
        for rate in [20.0, 60, 144] {
            let stage = try Stage(source)
            stage.run(1.01, rate: rate)
            XCTAssertEqual(stage.count("fixedTick"), 30, accuracy: 1, "\(rate)")
            XCTAssertEqual(stage.position("cart").x, 1, accuracy: 0.05, "\(rate)")
            XCTAssertEqual(stage.query("fixedTime").asDouble ?? 0, 1, accuracy: 0.05)
        }
        let second = try Stage(source, isMain: false)
        second.run(2)
        XCTAssertFalse(second.driver.wantsClock)
        XCTAssertEqual(second.count("fixedTick"), 0)
    }

    func testAFixedTickOverItsBudgetIsFrozen() throws {
        let stage = try Stage(scene("Mesh(.box).id(\"box\")", handlers: "on fixedTick(dt) {}\non budget3d(text) {}"), trust: .untrusted)
        var now: UInt64 = 0
        stage.driver.simulation.workNanoseconds = {
            now += 3_000_000
            return now
        }
        stage.run(10)
        XCTAssertEqual(stage.query("tickBudget").asRecord?["frozen"], .bool(true))
        XCTAssertEqual(stage.query("tickBudget").asRecord?["budgetMs"], .double(2))
        XCTAssertEqual(stage.count("fixedTick"), LoomTickBudget.warmupTicks + LoomTickBudget.overrunsToFreeze)
        XCTAssertEqual(stage.count("budget3d"), 1)
    }

    func testUntrustedScenesKeepTheirLimits() throws {
        let many = "for i in range(260) key i { Mesh(.box).position([i * 2, 0, 0]).body3d(.dynamic).id(\"b\\(i)\") }"
        let stage = try Stage(scene(many, ", timeScale: 4", handlers: "on fixedTick(dt) {}"), trust: .untrusted)
        XCTAssertEqual(stage.driver.simulation.physics?.world.bodyCount, 200)
        stage.run(1)
        XCTAssertEqual(stage.query("fixedTime").asDouble ?? 0, 1, accuracy: 0.05)
        XCTAssertLessThanOrEqual(stage.count("fixedTick"), 31)
        XCTAssertEqual(try Stage(scene(many)).driver.simulation.physics?.world.bodyCount, 260)
    }

    func testAWorldOverItsStepBudgetStopsAndAsksForNoFrames() throws {
        let stage = try Stage(scene(box))
        stage.driver.simulation.physics?.world.watchdog.enabled = true
        stage.driver.simulation.physics?.world.watchdog.clock = { 100 }
        stage.run(5)
        XCTAssertFalse(stage.driver.wantsClock)
        XCTAssertEqual(stage.driver.simulation.physics?.stats.steps, 60)
    }

    func testACameraSetByTheDocumentAndAShake() throws {
        let stage = try Stage(scene("Mesh(.box).size(2).material(.unlit(\"#ff0000\"))"))
        XCTAssertTrue(stage.draw())
        let still = stage.driver.pixels
        func point(_ x: Double, _ y: Double, _ z: Double) -> Value { .list([.double(x), .double(y), .double(z)]) }
        stage.perform("setCamera", point(4, 0, 20), point(4, 0, 0))
        XCTAssertTrue(stage.draw())
        XCTAssertNotEqual(stage.driver.pixels, still)
        XCTAssertFalse(stage.driver.wantsClock)
        stage.perform("setCamera")
        XCTAssertTrue(stage.draw())
        XCTAssertEqual(stage.driver.pixels, still)
        stage.perform("cameraShake", .double(1))
        XCTAssertTrue(stage.driver.wantsClock)
        stage.driver.advance(1 / 60)
        XCTAssertTrue(stage.draw())
        XCTAssertNotEqual(stage.driver.pixels, still)
        for _ in 0..<600 where stage.driver.wantsClock {
            stage.driver.advance(1 / 60)
            _ = stage.draw()
        }
        XCTAssertFalse(stage.driver.wantsClock)
        XCTAssertEqual(stage.driver.pixels, still)
    }

    func testTheFollowCameraKeepsItsDeadZone() throws {
        let stage = try Stage("""
        Scene3D(camera: .follow("box", offset: [0, 0, 20], size: 10, deadZone: [1, 1, 1], smoothing: 0), gravity: [0, 0, 0]) {
            Mesh(.box).body3d(.dynamic).id("box")
        }.frame(width: 100, height: 100)
        """)
        _ = stage.draw()
        func eye() -> Float { stage.driver.simulation.look(after: 0).eye.x }
        stage.perform("place", .string("box"), .double(0.5), .double(0), .double(0))
        stage.run(0.1)
        _ = stage.draw()
        XCTAssertEqual(eye(), 0, accuracy: 0.001)
        stage.perform("place", .string("box"), .double(3), .double(0), .double(0))
        stage.run(0.1)
        _ = stage.draw()
        XCTAssertEqual(eye(), 2.5, accuracy: 0.001)
    }

    func testTerrainCarriesBodiesAndASculptDropsThem() throws {
        let stage = try Stage(scene("Terrain(size: [32, 32], height: .flat(0)).body3d(.static).id(\"ground\")\nMesh(.sphere).position([0, 1, 0]).body3d(.dynamic).id(\"ball\")"))
        stage.driver.finishTerrain(within: 20)
        stage.driver.simulation.physics?.world.watchdog.enabled = false
        stage.run(5)
        XCTAssertFalse(stage.driver.wantsClock)
        let resting = stage.position("ball").y
        XCTAssertEqual(resting, (stage.query("height", .double(0), .double(0)).asDouble).map(Float.init) ?? .nan, accuracy: 0.7)
        stage.perform("sculpt", .string("ground"), .double(0), .double(0), .double(4), .double(-2))
        XCTAssertTrue(stage.driver.wantsClock)
        stage.driver.finishTerrain(within: 20)
        stage.run(2)
        XCTAssertLessThan(stage.position("ball").y, resting - 1)
    }

    func testACharacterWalksJumpsAndArrives() throws {
        let hero = "Mesh(.box).size([0.8, 1.8, 0.8]).position([0, -1.5, 0]).body3d(.character).id(\"hero\")"
        let stage = try Stage(scene(floor + "\n" + hero, handlers: "on arrive3d(id) {}"))
        stage.run(0.5)
        XCTAssertEqual(stage.query("grounded", .string("hero")), .bool(true))
        stage.perform("walk", .string("hero"), .double(2), .double(0))
        stage.run(1)
        XCTAssertEqual(stage.position("hero").x, 2, accuracy: 0.2)
        let low = stage.position("hero").y
        stage.perform("jump", .string("hero"))
        stage.run(0.2)
        XCTAssertGreaterThan(stage.position("hero").y, low + 0.3)
        stage.run(2)
        stage.perform("walk", .string("hero"), .double(0), .double(0))
    }

    func testAnimationEventsReachTheDocument() throws {
        let asset = try Model3DAsset(id: "rig", payload: DemoRig3D.payload())
        let clip = try XCTUnwrap(asset.clips.first)
        let model = "Model(\"rig\").play(\"\(clip.name)\").events([\"\(clip.name)\": [[0.05, \"step\"]]]).id(\"hero\")"
        let stage = try Stage(scene(model, handlers: "on animationEvent(name, id) {}"), resolver: { _ in asset })
        _ = stage.draw()
        stage.run(0.2)
        XCTAssertEqual(stage.events, ["animationEvent step hero"])
    }

    func testNavigateWalksToThePointAndReports() throws {
        let nodes = """
        Mesh(.box).size([16, 1, 6]).position([4, -0.5, 0]).body3d(.static).navmesh()
        Mesh(.box).size([0.6, 1.8, 0.6]).position([-2, 1, -2]).body3d(.character).id("hero")
        """
        let stage = try Stage(scene(nodes, handlers: "on arrive3d(id) {}"))
        stage.run(1)
        stage.perform("navigate", .string("hero"), .double(9), .double(0), .double(2), .double(4))
        stage.run(5)
        XCTAssertEqual(stage.events, ["arrive3d hero"])
        XCTAssertEqual(stage.position("hero").x, 9, accuracy: 0.2)
        XCTAssertEqual(stage.position("hero").z, 2, accuracy: 0.2)
    }

    func testDriveAndMotorTurnWheelsAndHinges() throws {
        let nodes = """
        Mesh(.plane).size([200, 1, 200]).body3d(.static)
        Mesh(.box).size([1.6, 0.5, 3]).position([0, 1, 0]).body3d(.vehicle, engine: 8, steer: 30).id("car")
        for i in range(4) key i {
            Mesh(.cylinder).size([0.7, 0.3, 0.7]).rotation([0, 0, 90]).position([i % 2 == 0 ? -0.9 : 0.9, 0.75, i < 2 ? -1.1 : 1.1]).body3d(.wheel, vehicle: "car").id("w\\(i)")
        }
        Mesh(.box).position([20, 5, 0]).body3d(.dynamic).joint3d(kind: .hinge, axis: [0, 0, 1], motor: 0, force: 800).id("mill")
        """
        let stage = try Stage(scene(nodes))
        stage.run(2)
        stage.perform("drive", .string("car"), .double(1))
        stage.perform("motor", .string("mill"), .double(90))
        stage.run(2)
        XCTAssertLessThan(stage.position("car").z, -3)
        let car = stage.query("vehicle", .string("car")).asRecord
        XCTAssertEqual(car?["wheels"], .int(4))
        XCTAssertGreaterThan(car?["speed"]?.asDouble ?? 0, 1)
        let spin = stage.query("body", .string("mill")).asRecord?["spin"]?.asList?.last?.asDouble ?? 0
        XCTAssertEqual(abs(spin), .pi / 2, accuracy: 0.05)
    }

    func testStrangeArgumentsKeepThePlacesFinite() throws {
        let stage = try Stage(scene(floor + "\n" + box))
        let strange: [Value] = [.null, .string("box"), .double(.nan), .double(.infinity), .double(-1e300), .int(.max), .list([]), .list([.double(.nan), .double(1), .double(2)]), .record([:])]
        for function in LoomStandardLibrary.g3d.functions {
            for value in strange {
                for arguments in [[], [value], [.string("box"), value], [.string("box"), value, value, value, value, value]] as [[Value]] {
                    if case .action = function.kind { stage.driver.perform(function.name, arguments) } else { _ = stage.driver.query(function.name, arguments) }
                }
            }
            stage.driver.advance(1 / 60)
        }
        _ = stage.draw()
        let place = stage.position("box")
        XCTAssertTrue(place.x.isFinite && place.y.isFinite && place.z.isFinite)
    }
}
