#if os(Linux) || os(Windows)
@testable import LoomDesktop
import LoomCompiler
import LoomCore
import XCTest

final class ScenePhysicsTests: XCTestCase {
    private let size = CGSize(width: 200, height: 200)
    private var time = 0.0

    private func open(_ source: String, drawCost: Double = 1) throws -> Screen {
        time = 0
        let screen = try Screen(document: LoomCompiler.compile("import g3d\n" + source), title: "", size: size, state: [:])
        screen.clock.uptime = { 0 }
        screen.scenes?.drawCost = { _ in drawCost }
        screen.frame(size, scale: 1, time: 0)
        return screen
    }

    private func scene(_ nodes: String, _ arguments: String = "") -> String {
        """
        Scene3D(camera: .ortho(size: 10, position: [0, 0, 20], target: [0, 0, 0])\(arguments)) {
            \(nodes)
        }
        """
    }

    private let whole = ".frame(width: 200, height: 200)"
    private let floor = "Mesh(.box).size([20, 1, 20]).position([0, -3, 0]).body3d(.static).id(\"floor\")"
    private let box = "Mesh(.box).size(2).material(.unlit(\"#ff0000\")).position([0, 2, 0]).body3d(.dynamic, drag: true).id(\"box\")"

    private func run(_ screen: Screen, _ seconds: Double) {
        for _ in 0..<Int((seconds * 60).rounded()) {
            time += 1.0 / 60
            screen.frame(size, scale: 1, time: time)
        }
    }

    private func place(_ screen: Screen, _ id: String) throws -> [Double] {
        try XCTUnwrap(screen.queryScene("g3d.position", [.string(id)]).asList).compactMap(\.asDouble)
    }

    private func click(_ screen: Screen, _ point: CGPoint) {
        screen.down(point, button: 0, clicks: 1, modifiers: 0)
        screen.up(point, button: 0, clicks: 1, modifiers: 0)
    }

    func testABoxFallsOnTheFloorAndTheWindowComesToRest() throws {
        let screen = try open("""
        state hits = []
        state rests = 0
        on collide3d(a, b, speed) { hits = hits + [a + "|" + b] }
        on settle3d() { rests += 1 }
        \(scene(floor + "\n" + box))\(whole)
        """)
        let scenes = try XCTUnwrap(screen.scenes)
        XCTAssertTrue(scenes.isRunning)
        run(screen, 0.5)
        XCTAssertEqual(try place(screen, "box")[1], 2 - 0.5 * 9.81 * 0.25, accuracy: 0.2)
        run(screen, 5)
        XCTAssertEqual(try place(screen, "box")[1], -1.5, accuracy: 0.05)
        XCTAssertEqual(screen.runtime.value(of: "hits")?.asList?.count, 1)
        XCTAssertEqual(screen.runtime.value(of: "rests"), .int(1))
        XCTAssertFalse(scenes.isRunning)
        XCTAssertNil(screen.clock.next)
        let picture = try XCTUnwrap(scenes.picture(0))
        func red(_ x: Int, _ y: Int) -> Bool { picture.pixels[(y * 200 + x) * 4] == 255 }
        XCTAssertTrue(red(100, 130))
        XCTAssertFalse(red(100, 60))
    }

    func testASceneThatDrawsSlowlyFallsAtTheSameSpeed() throws {
        func fall(_ cost: Double) throws -> Double {
            let screen = try open(scene(box) + whole, drawCost: cost)
            run(screen, 1)
            return try place(screen, "box")[1]
        }
        XCTAssertEqual(try fall(1), 2 - 9.81 / 2, accuracy: 0.4)
        XCTAssertEqual(try fall(50), try fall(1), accuracy: 1.2)
    }

    func testAPausedWorldAsksForNoFrames() throws {
        let screen = try open("state still = true\n" + scene(box, ", paused: still") + whole)
        run(screen, 0.5)
        XCTAssertEqual(screen.scenes?.isRunning, false)
        XCTAssertNil(screen.clock.next)
        XCTAssertEqual(try place(screen, "box"), [0, 2, 0])
        screen.runtime.set("still", .bool(false))
        run(screen, 0.5)
        XCTAssertLessThan(try place(screen, "box")[1], 1.5)
    }

    func testAButtonPushesABodyAndReadsItsPlace() throws {
        let screen = try open("""
        state x = 0.0
        VStack(spacing: 0) {
            \(scene(box, ", gravity: [0, 0, 0]")).frame(width: 200, height: 100)
            Rect().fill("#ffffff").frame(width: 200, height: 50).onTap { g3d.setVelocity("box", 3, 0, 0) }
            Rect().fill("#00ff00").frame(width: 200, height: 50).onTap { x = g3d.position("box")[0] }
        }
        """)
        run(screen, 1)
        XCTAssertEqual(screen.scenes?.isRunning, false)
        click(screen, CGPoint(x: 100, y: 125))
        run(screen, 0.5)
        XCTAssertEqual(screen.scenes?.isRunning, true)
        click(screen, CGPoint(x: 100, y: 175))
        XCTAssertEqual(screen.runtime.value(of: "x")?.asDouble ?? 0, 1.4, accuracy: 0.05)
    }

    func testThePointerCarriesADraggableBodyAndTapsTheOthers() throws {
        let screen = try open("""
        state taps = []
        on tap3d(id, x, y, z) { taps = taps + [id] }
        \(scene(box + "\nMesh(.box).size(2).position([0, -3, 0]).body3d(.dynamic).id(\"still\")", ", gravity: [0, 0, 0]"))\(whole)
        """)
        let start = CGPoint(x: 100, y: 60)
        screen.down(start, button: 0, clicks: 1, modifiers: 0)
        screen.move(CGPoint(x: 160, y: 60), held: true)
        run(screen, 0.5)
        XCTAssertGreaterThan(try place(screen, "box")[0], 2)
        screen.up(CGPoint(x: 160, y: 60), button: 0, clicks: 1, modifiers: 0)
        XCTAssertEqual(screen.runtime.value(of: "taps"), .list([]))
        click(screen, CGPoint(x: 100, y: 160))
        XCTAssertEqual(screen.runtime.value(of: "taps"), .list([.string("still")]))
        XCTAssertEqual(try place(screen, "still"), [0, -3, 0])
    }

    func testACancelledPressLetsTheBodyGo() throws {
        let screen = try open(scene(box) + whole)
        screen.down(CGPoint(x: 100, y: 60), button: 0, clicks: 1, modifiers: 0)
        run(screen, 0.2)
        XCTAssertEqual(screen.scenes?.holdsBody, true)
        screen.move(CGPoint(x: 100, y: 60), held: false)
        XCTAssertEqual(screen.scenes?.holdsBody, false)
        run(screen, 1)
        XCTAssertLessThan(try place(screen, "box")[1], 0)
    }

    func testAnActionReachesTheSceneThatHoldsItsNode() throws {
        let second = "Mesh(.box).size(2).body3d(.dynamic).id(\"other\")"
        let screen = try open("""
        VStack(spacing: 0) {
            \(scene(box, ", gravity: [0, 0, 0]")).frame(width: 200, height: 100)
            \(scene(second, ", gravity: [0, 0, 0]")).frame(width: 200, height: 50)
            Rect().fill("#ffffff").frame(width: 200, height: 50).onTap { g3d.setVelocity("other", 2, 0, 0) }
        }
        """)
        click(screen, CGPoint(x: 100, y: 175))
        run(screen, 0.5)
        XCTAssertEqual(try place(screen, "box"), [0, 2, 0])
        XCTAssertEqual(try place(screen, "other")[0], 1, accuracy: 0.1)
    }

    func testAFixedTickMovesAKinematicBodyByItsState() throws {
        let screen = try open("""
        state x = 0.0
        on fixedTick(dt) { x = x + dt }
        \(scene("Mesh(.box).position([x, 0, 0]).body3d(.kinematic).id(\"cart\")"))\(whole)
        """)
        run(screen, 1)
        XCTAssertEqual(screen.runtime.value(of: "x")?.asDouble ?? 0, 1, accuracy: 0.05)
        XCTAssertEqual(try place(screen, "cart")[0], 1, accuracy: 0.05)
    }

    func testAnAppearHandlerFindsTheScene() throws {
        let screen = try open(scene(box, ", gravity: [0, 0, 0]") + whole + ".onAppear { g3d.setVelocity(\"box\", 2, 0, 0) }")
        run(screen, 0.5)
        XCTAssertGreaterThan(try place(screen, "box")[0], 0.8)
    }

    func testASceneWithoutBodiesStaysAtRest() throws {
        let screen = try open(scene("Mesh(.box).id(\"box\")") + whole)
        XCTAssertEqual(screen.scenes?.isRunning, false)
        XCTAssertNil(screen.clock.next)
        XCTAssertEqual(screen.queryScene("g3d.velocity", [.string("box")]), .null)
    }
}
#endif
