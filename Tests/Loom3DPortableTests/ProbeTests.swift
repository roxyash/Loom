@testable import Loom3D
import LoomCompiler
@testable import LoomCore
import LoomSIMD
import XCTest

final class ProbeTests: XCTestCase {
    final class Stage {
        var runtime: LoomRuntime!
        var driver: SceneDriver3D!
        var events: [String] = []

        init(_ source: String, asset: Model3DAsset? = nil) throws {
            let document = try LoomCompiler.compile(source)
            let libraries = SceneDriver3D.installingPhysics(in: LoomLibraries.standard, for: document, scenes: { [weak self] in [self?.driver].compactMap { $0 } }, redraw: {})
            runtime = LoomRuntime(document: document, libraries: libraries, trust: .app)
            driver = SceneDriver3D(trust: .app, handlers: Set(document.handlers.map(\.name))) { [weak self] name, args in
                self?.events.append(([name] + args.map(\.text)).joined(separator: " "))
                _ = self?.runtime.handle(name, args)
            }
            if let asset { driver.scene.modelResolver = { _, _ in asset } }
            sync()
            _ = driver.draw(width: 100, height: 100)
        }

        func sync() {
            _ = runtime.flush()
            var node = runtime.root.kind == .scene3D ? runtime.root : nil
            runtime.root.forEachDescendant { if $0.kind == .scene3D { node = $0 } }
            node?.frame = CGRect(x: 0, y: 0, width: 100, height: 100)
            if let node { driver.sync(node) }
        }

        func run(_ seconds: Double) {
            for _ in 0..<Int(seconds * 60) {
                driver.advance(1.0 / 60)
                sync()
                _ = driver.draw(width: 100, height: 100)
            }
        }

        var middle: String { driver.tapArguments(at: CGPoint(x: 50, y: 50))?.dropFirst().map(\.text).joined(separator: " ") ?? "none" }
        func go() { _ = runtime.handle("go", []); sync() }
        func value(_ name: String) -> String { runtime.value(of: name)?.text ?? "nil" }
    }

    func follow(_ options: String, _ action: String = "g3d.place(\"hero\", 6, 1, 0)") throws -> Stage {
        try Stage("""
        import g3d
        on go() { \(action) }
        Scene3D(camera: .follow("hero", offset: [0, 10, 0.1], smoothing: 0\(options)), gravity: [0, 0, 0], shadows: false) {
            Mesh(.box).position([0, 1, 0]).body3d(.dynamic).id("hero")
        }.frame(width: 100, height: 100)
        """)
    }

    func testCamera() throws {
        for options in ["", ", deadZone: [2, 0, 2]", ", lookAhead: 0.5, lookAheadSmoothing: 0", ", bounds: [[-3, 0, -3], [3, 5, 3]]", ", shake: 0.4"] {
            let stage = try follow(options)
            let before = stage.driver.pixels
            stage.go()
            stage.run(1)
            print("PROBE camera\(options): middle \(stage.middle) clock \(stage.driver.wantsClock) changed \(stage.driver.pixels != before)")
            let moving = try follow(options, "g3d.setVelocity(\"hero\", 3, 0, 0)")
            moving.go()
            moving.run(1)
            print("PROBE camera moving\(options): middle \(moving.middle) hero \(moving.driver.scene.node("hero")!.worldPosition)")
        }
        let shaken = try follow(", shake: 0.4, shakeDecay: 1", "g3d.cameraShake(1)")
        shaken.run(3)
        let before = shaken.driver.pixels
        shaken.go()
        let clock = shaken.driver.wantsClock
        shaken.run(0.1)
        print("PROBE cameraShake: clock \(clock) changed \(shaken.driver.pixels != before)")
        let set = try follow("", "g3d.setCamera([4, 5, 4], [4, 0, 0])")
        let still = set.driver.pixels
        set.go()
        set.run(0.1)
        print("PROBE setCamera: changed \(set.driver.pixels != still) middle \(set.middle)")
    }

    func testNavigation() throws {
        let stage = try Stage("""
        import g3d
        state path = "-"
        state near = "-"
        state route = "-"
        state reach = "-"
        state free = "-"
        state arrived = ""
        on arrive3d(id) { arrived = id }
        on go() {
            path = "\\(count(g3d.navPath(-2, 0, -2, 9, 0, 2) ?? []))"
            near = "\\(g3d.navNearest(20, 3, 0) ?? "nil")"
            route = "\\(count(g3d.path("grid", [0, 0], [8, 8]) ?? []))"
            reach = "\\(g3d.reachable("grid", [0, 0], [8, 8]) ?? "nil")"
            free = "\\(g3d.nearestFree("grid", [4, 4]) ?? "nil")"
            g3d.navigate("hero", 9, 0, 2, 4)
        }
        Scene3D {
            Mesh(.box).size([16, 1, 6]).position([4, -0.5, 0]).body3d(.static).navmesh()
            Mesh(.box).size([0.6, 1.8, 0.6]).position([-2, 1, -2]).body3d(.character).id("hero")
            NavGrid("grid", origin: [0, 0], size: [10, 10], cell: 0.5, blocked: [[4, 4, 1]])
        }.frame(width: 100, height: 100)
        """)
        stage.run(1)
        stage.go()
        print("PROBE nav: path \(stage.value("path")) near \(stage.value("near")) grid path \(stage.value("route")) reachable \(stage.value("reach")) nearestFree \(stage.value("free"))")
        stage.run(5)
        print("PROBE navigate: hero \(stage.driver.scene.node("hero")!.worldPosition) arrived '\(stage.value("arrived"))' events \(stage.events)")
    }

    func testAnimationEvent() throws {
        let asset = try Model3DAsset(id: "rig", payload: DemoRig3D.payload())
        let clip = asset.clips[0].name
        let stage = try Stage("""
        on animationEvent(name, id) { let x = name }
        Scene3D { Model("rig").play("\(clip)").events(["\(clip)": [[0.05, "step"]]]).id("hero") }.frame(width: 100, height: 100)
        """, asset: asset)
        stage.run(0.3)
        print("PROBE animationEvent: events \(stage.events)")
    }

    func testSoft() throws {
        for kind in ["cloth", "soft", "rope", "chain", "fluid"] {
            do {
                let stage = try Stage("""
                Scene3D(camera: .ortho(size: 8, position: [0, 0, 10]), shadows: false) {
                    Mesh(.box).size([10, 1, 10]).position([0, -3, 0]).body3d(.static)
                    Mesh(.sphere).size(2).position([0, 1, 0]).body3d(.\(kind)).id("soft")
                }.frame(width: 100, height: 100)
                """)
                let before = stage.driver.pixels, start = stage.driver.scene.node("soft")!.bodyPos.y
                stage.run(2)
                print("PROBE soft \(kind): deformables \(stage.driver.physics?.deformables.count ?? -1) y \(start) -> \(stage.driver.scene.node("soft")!.bodyPos.y) drawn \(stage.driver.pixels != before) clock \(stage.driver.wantsClock)")
            } catch { print("PROBE soft \(kind): \(error)") }
        }
    }
}
