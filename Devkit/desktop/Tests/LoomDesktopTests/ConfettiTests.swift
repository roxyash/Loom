#if os(Linux) || os(Windows)
@testable import LoomDesktop
@testable import Loom2D
import LoomCompiler
import LoomCore
import XCTest

final class ConfettiTests: XCTestCase {
    private let size = CGSize(width: 320, height: 480)
    private var time = 0.0

    private static let example = """
    import p2d
    state premium = false
    state rests = 0
    on settle() { rests += 1 }
    Physics {
        Rect().fill("#ffffff").frame(width: 320, height: 480)
        Button("Subscribe") {
            premium = true
            p2d.burst(160, 300, 120, 700, ["#ff0000"])
        }.frame(width: 200, height: 60).offset(x: 60, y: 400).id("buy")
    }.frame(width: 320, height: 480).id("sky")
    """

    private func open(_ source: String = ConfettiTests.example) throws -> Screen {
        time = 0
        let screen = try Screen(document: try LoomCompiler.compile(source), title: "", size: size, state: [:])
        screen.clock.uptime = { 0 }
        screen.frame(size, scale: 1, time: 0)
        return screen
    }

    private func run(_ screen: Screen, _ seconds: Double) {
        for _ in 0..<Int((seconds * 60).rounded()) {
            time += 1.0 / 60
            screen.frame(size, scale: 1, time: time)
        }
    }

    private func pieces(_ screen: Screen, in id: String = "sky") throws -> [ConfettiPiece] {
        var found: [ConfettiPiece] = []
        let bodies = try XCTUnwrap(screen.painter.bodies)
        let root = screen.runtime.root
        bodies.confetti(in: try XCTUnwrap(root?.style.id == id ? root : screen.element(withId: id))) { found.append($0) }
        return found
    }

    func testATapThrowsConfettiThatFadesAndAsksForNoMoreFrames() throws {
        let screen = try open()
        XCTAssertTrue(screen.clock.frames.isEmpty)
        let point = CGPoint(x: 160, y: 430)
        screen.down(point, button: 0, clicks: 1, modifiers: 0)
        screen.up(point, button: 0, clicks: 1, modifiers: 0)
        XCTAssertEqual(screen.runtime.value(of: "premium"), .bool(true))
        XCTAssertFalse(screen.clock.frames.isEmpty)
        run(screen, 0.2)
        let thrown = try pieces(screen)
        XCTAssertEqual(thrown.count, 120)
        XCTAssertTrue(thrown.allSatisfy { $0.ink == Ink(1, 0, 0) && $0.center.y < 300 })
        run(screen, 5)
        XCTAssertEqual(try pieces(screen).count, 0)
        XCTAssertTrue(screen.clock.frames.isEmpty)
        XCTAssertNil(screen.clock.next)
        XCTAssertEqual(screen.runtime.value(of: "rests"), .int(1))
    }

    func testColorsComeFromTheTheme() throws {
        let screen = try open()
        try XCTUnwrap(screen.physicsSimulation).perform("p2d.burst", [.int(160), .int(300), .int(40), .int(600), .list([.string("accent")])])
        run(screen, 0.1)
        let accent = try XCTUnwrap(screen.painter.palette.ink(.token("accent")))
        XCTAssertEqual(Set(try pieces(screen).map { $0.ink.packed >> 8 }), [accent.packed >> 8])
    }

    func testTheReachHoldsEveryCornerOfAPiece() {
        let square = ConfettiPiece(center: CGPoint(x: 10, y: 20), across: CGPoint(x: 3, y: 4), down: CGPoint(x: -4, y: 3), ink: .clear, isRound: false)
        XCTAssertEqual(square.reach, CGRect(x: 3, y: 13, width: 14, height: 14))
        let round = ConfettiPiece(center: CGPoint(x: 10, y: 20), across: CGPoint(x: 3, y: 4), down: CGPoint(x: -4, y: 3), ink: .clear, isRound: true)
        XCTAssertEqual(round.reach, CGRect(x: 5, y: 15, width: 10, height: 10))
    }

    private func shot(_ source: String, _ prepare: (Screen) -> Void = { _ in }) throws -> Data {
        let screen = try open(source)
        prepare(screen)
        let file = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString + ".png")
        defer { try? FileManager.default.removeItem(at: file) }
        XCTAssertTrue(try Desktop.run(screen, Options(["confetti.loom", "--shot", file.path])))
        return try Data(contentsOf: file)
    }

    func testThePiecesAreDrawnOverTheContentAndNotOutsideTheContainer() throws {
        func page(_ view: String) -> String { "ZStack(align: .topLeading) { \(view) }.frame(width: 320, height: 480)" }
        func burst(_ screen: Screen) {
            screen.physicsSimulation?.perform("p2d.burst", [.int(100), .int(100), .int(200), .int(300)])
            run(screen, 0.15)
            screen.physicsSimulation?.stop()
        }
        let covered = page("Physics { Rect().fill(\"#ffffff\").frame(width: 200, height: 200) }.frame(width: 200, height: 200)")
        let empty = page("Physics {}.frame(width: 200, height: 200)")
        XCTAssertNotEqual(try shot(covered, burst), try shot(covered))
        XCTAssertNotEqual(try shot(empty, burst), try shot(empty))
        func outside(_ screen: Screen) {
            screen.physicsSimulation?.perform("p2d.burst", [.int(100), .int(400), .int(200), .int(10)])
            run(screen, 0.05)
            screen.physicsSimulation?.stop()
        }
        let open = page("Physics(bounds: false, gravity: [0, 0]) {}.frame(width: 200, height: 200)")
        XCTAssertEqual(try shot(open, outside), try shot(open))
    }

    func testThePiecesFollowTheCameraAndStartWhereTheTapIsShown() throws {
        let page = """
        import p2d
        on tap(x, y) { p2d.burst(x, y, 60, 0) }
        ZStack(align: .topLeading) {
            Physics(gravity: [0, 0], bounds: false, camera: .fixed(at: [1000, 1000], zoom: 2)) {}.frame(width: 200, height: 200).id("sky")
        }.frame(width: 320, height: 480)
        """
        func tap(_ screen: Screen) {
            screen.down(CGPoint(x: 150, y: 60), button: 0, clicks: 1, modifiers: 0)
            screen.up(CGPoint(x: 150, y: 60), button: 0, clicks: 1, modifiers: 0)
            run(screen, 1.0 / 60)
        }
        let screen = try open(page)
        tap(screen)
        let thrown = try pieces(screen)
        XCTAssertEqual(thrown.count, 60)
        XCTAssertTrue(thrown.allSatisfy { abs($0.center.x - 1025) < 1 && abs($0.center.y - 980) < 1 })
        func burst(_ x: Int, _ y: Int) -> (Screen) -> Void {
            {
                $0.physicsSimulation?.perform("p2d.burst", [.int(x), .int(y), .int(60), .int(0)])
                self.run($0, 1.0 / 60)
            }
        }
        let still = try shot(page)
        XCTAssertNotEqual(try shot(page, tap), still)
        XCTAssertNotEqual(try shot(page, burst(1000, 1000)), still)
        XCTAssertEqual(try shot(page, burst(100, 100)), still)
        XCTAssertEqual(try shot(page, burst(1070, 1000)), still)
    }

    func testARowThatIsReusedShowsNoPiecesOrLettersOfTheOldRow() throws {
        prepareDesktopText()
        let screen = try open("""
        import p2d
        ScrollView {
            List(spacing: 0) {
                for row in range(200) key row {
                    Physics { Text("Same").letters().id("title-\\(row)") }.frame(width: 320, height: 80).id("row-\\(row)")
                }
            }
        }.fillWidth().fillHeight()
        """)
        let physics = try XCTUnwrap(screen.physicsSimulation), bodies = try XCTUnwrap(screen.painter.bodies)
        physics.perform("p2d.burst", [.int(160), .int(40), .int(50), .int(300), .null, .string("row-1")])
        physics.perform("p2d.jump", [.string("title-1")])
        run(screen, 0.1)
        let row = try XCTUnwrap(screen.element(withId: "row-1")), title = try XCTUnwrap(screen.element(withId: "title-1"))
        XCTAssertEqual(try pieces(screen, in: "row-1").count, 50)
        XCTAssertNotNil(bodies.flight(of: title))
        screen.change(0) { $0.root.scrollOffset.y = 8000 }
        run(screen, 1.0 / 60)
        let next = row.style.id
        XCTAssertNotEqual(next, "row-1")
        XCTAssertTrue(try XCTUnwrap(screen.element(withId: next)) === row)
        XCTAssertEqual(try pieces(screen, in: next).count, 0)
        XCTAssertNil(bodies.flight(of: title))
        run(screen, 0.1)
        XCTAssertTrue(screen.clock.frames.isEmpty)
    }

    func testADocumentWithoutConfettiHoldsNoPieces() throws {
        let screen = try open()
        run(screen, 1)
        XCTAssertNil(screen.physicsSimulation?.particles)
        XCTAssertTrue(screen.clock.frames.isEmpty)
    }
}
#endif
