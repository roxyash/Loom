#if os(Linux) || os(Windows)
@testable import LoomDesktop
@testable import Loom2D
import LoomCompiler
import LoomCore
import XCTest

final class LettersTests: XCTestCase {
    private let size = CGSize(width: 320, height: 240)
    private var time = 0.0

    override func setUp() { prepareDesktopText() }

    private func source(_ text: String, _ modifiers: String = "", letters: String = "") -> String {
        """
        import p2d
        state text = \(text)
        state ink = "#101010"
        state rests = 0
        on settle() { rests += 1 }
        Physics {
            VStack(align: .leading) {
                Text(text).font(size: 20).color(ink).frame(width: 240)\(modifiers).letters(\(letters)).id("title")
            }.padding(40)
        }.frame(width: 320, height: 240).background("#ffffff")
        """
    }

    private func open(_ source: String) throws -> Screen {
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

    private func jump(_ screen: Screen) { screen.physicsSimulation?.perform("p2d.jump", [.string("title")]) }

    private func flight(_ screen: Screen) throws -> LetterFlight? {
        try XCTUnwrap(screen.painter.bodies).flight(of: try XCTUnwrap(screen.element(withId: "title")))
    }

    func testALetterIsAClusterAsShaped() throws {
        for (text, count) in [("\"abc\"", 3), ("\"a b  c\"", 3), ("\"e\u{301}👍🏽👨‍👩‍👧\"", 3), ("\"\"", 0), ("\"  \"", 0)] {
            let screen = try open(source(text))
            jump(screen)
            XCTAssertEqual(screen.physicsSimulation?.letterBodies, count, text)
        }
    }

    func testLinesAndRightToLeftTextKeepTheirPlaces() throws {
        let wrapped = try open(source("\"one two three four five six seven eight nine\""))
        jump(wrapped)
        let lines = try XCTUnwrap(try flight(wrapped)).frames
        XCTAssertGreaterThan(Set(lines.map(\.minY)).count, 1)
        XCTAssertTrue(lines.allSatisfy { $0.minX >= 0 && $0.maxX <= 241 })
        let hebrew = try open(source("\"שלום\""))
        jump(hebrew)
        let letters = try XCTUnwrap(try flight(hebrew)).frames
        XCTAssertEqual(letters.count, 4)
        XCTAssertEqual(letters.map(\.minX), letters.map(\.minX).sorted(by: >))
    }

    func testTheLettersOfACutTextIncludeTheEllipsis() throws {
        let screen = try open(source("\"one two three four five six seven eight nine\"", ".lineLimit(1)"))
        jump(screen)
        let flight = try XCTUnwrap(try flight(screen)), placed = screen.painter.type.placed(try XCTUnwrap(screen.element(withId: "title")))
        XCTAssertTrue(placed.block.truncated)
        XCTAssertEqual(flight.frames.map(\.maxX).max() ?? 0, placed.origin.x + CGFloat(placed.block.widths[0]), accuracy: 1)
    }

    func testTheTextComesBackAndNoFrameIsAskedFor() throws {
        let screen = try open(source("\"Hover me\""))
        XCTAssertNil(try flight(screen))
        XCTAssertTrue(screen.clock.frames.isEmpty)
        jump(screen)
        run(screen, 0.15)
        XCTAssertNotNil(try flight(screen))
        run(screen, 6)
        XCTAssertNil(try flight(screen))
        XCTAssertEqual(screen.physicsSimulation?.letterBodies, 0)
        XCTAssertEqual(screen.runtime.value(of: "rests"), .int(1))
        XCTAssertTrue(screen.clock.frames.isEmpty)
        XCTAssertNil(screen.clock.next)
    }

    func testANewTextColorOrPlaceEndsTheLetters() throws {
        for (name, value) in [("text", Value.string("Other")), ("ink", .string("#ff0000"))] {
            let screen = try open(source("\"Hover me\""))
            jump(screen)
            run(screen, 0.1)
            let flight = try XCTUnwrap(try flight(screen))
            screen.runtime.set(name, value)
            screen.frame(size, scale: 1, time: time)
            XCTAssertFalse(flight.isActive, name)
            run(screen, 0.1)
            XCTAssertEqual(screen.physicsSimulation?.activeLetterSets, 0)
            XCTAssertTrue(screen.clock.frames.isEmpty)
        }
    }

    func testABackgroundBehindTheTextEndsTheLetters() throws {
        let screen = try open("""
        import p2d
        state marked = false
        Physics { Text(spans: [["text": "Hover me", "background": marked ? "red" : null, "backgroundPadding": 0]]).letters().id("title") }.frame(width: 320, height: 240)
        """)
        jump(screen)
        run(screen, 0.1)
        let flight = try XCTUnwrap(try flight(screen))
        screen.runtime.set("marked", .bool(true))
        screen.frame(size, scale: 1, time: time)
        XCTAssertFalse(flight.isActive)
    }

    func testARollEndsTheLettersAndLetsNoneFly() throws {
        let screen = try open("""
        import p2d
        state waits = false
        Physics { Text("128").roll(pending: waits, at: 0).letters().id("title") }.frame(width: 320, height: 240)
        """)
        jump(screen)
        run(screen, 0.1)
        let flight = try XCTUnwrap(try flight(screen))
        screen.runtime.set("waits", .bool(true))
        screen.frame(size, scale: 1, time: time)
        XCTAssertFalse(flight.isActive)
        jump(screen)
        run(screen, 0.1)
        XCTAssertEqual(screen.physicsSimulation?.activeLetterSets, 0)
        XCTAssertTrue(screen.clock.frames.isEmpty)
    }

    func testStringsOfKeyframesEndTheLettersAndLetNoneFly() throws {
        let screen = try open("""
        import p2d
        state plays = false
        Physics { Text("Hover me").keyframes(text: plays ? ["A", "B"] : [], duration: 1).letters().id("title") }.frame(width: 320, height: 240)
        """)
        jump(screen)
        run(screen, 0.1)
        let flight = try XCTUnwrap(try flight(screen))
        screen.runtime.set("plays", .bool(true))
        screen.frame(size, scale: 1, time: time)
        XCTAssertFalse(flight.isActive)
        jump(screen)
        run(screen, 0.1)
        XCTAssertEqual(screen.physicsSimulation?.activeLetterSets, 0)
        run(screen, 1.5)
        XCTAssertTrue(screen.clock.frames.isEmpty)
        jump(screen)
        run(screen, 0.1)
        XCTAssertNotNil(try self.flight(screen))
    }

    func testTextThatCannotSplitStays() throws {
        for modifiers in [".underline()", ".strikethrough()", ".markdown(.rich)"] {
            let screen = try open(source(modifiers == ".markdown(.rich)" ? "\"a ||secret|| here\"" : "\"plain\"", modifiers))
            jump(screen)
            XCTAssertEqual(screen.physicsSimulation?.activeLetterSets, 0, modifiers)
            XCTAssertTrue(screen.clock.frames.isEmpty)
        }
    }

    private func shot(_ source: String, _ steps: [String] = []) throws -> Data {
        let screen = try Screen(document: try LoomCompiler.compile(source), title: "", size: size, state: [:])
        let file = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString + ".png")
        defer { try? FileManager.default.removeItem(at: file) }
        XCTAssertTrue(try Desktop.run(screen, Options(["letters.loom", "--shot", file.path] + steps)))
        return try Data(contentsOf: file)
    }

    func testLettersAreDrawnInTheAirAndThePlainTextReturnsExactly() throws {
        for scale in ["1", "1.25"] {
            func shot(_ source: String, waits: Int? = nil) throws -> Data {
                try self.shot(source, ["--scale", scale] + (waits.map { ["--tap", "title"] + (0..<$0).flatMap { _ in ["--wait", "0.03"] } } ?? []))
            }
            let page = source("\"AV To fi שלום 👍🏽\"", ".onTap { p2d.jump(\"title\") }"), still = try shot(page)
            XCTAssertEqual(Set([try shot(source("\"\"")), still, try shot(page, waits: 3)]).count, 3, scale)
            XCTAssertEqual(try shot(page, waits: 240), still, scale)
        }
    }

    func testTheLettersFollowTheCamera() throws {
        func page(_ text: String) -> String {
            source(text, ".onTap { p2d.jump(\"title\") }").replacingOccurrences(of: "Physics {", with: "Physics(bounds: false, camera: .fixed(at: [1000, 1000], zoom: 1.5)) {").replacingOccurrences(of: ".padding(40)", with: ".offset(x: 920, y: 980)")
        }
        func steps(_ waits: Int) -> [String] { ["--tap", "title"] + (0..<waits).flatMap { _ in ["--wait", "0.03"] } }
        let text = page("\"AV To fi\""), still = try shot(text)
        XCTAssertEqual(Set([try shot(page("\"\"")), still, try shot(text, steps(3))]).count, 3)
        XCTAssertEqual(try shot(text, steps(240)), still)
        let screen = try open(text), title = try XCTUnwrap(screen.element(withId: "title"))
        let point = screen.window(title).apply(CGPoint(x: 30, y: title.frame.height / 2))
        XCTAssertTrue(CGRect(origin: .zero, size: size).contains(point))
        screen.down(point, button: 0, clicks: 1, modifiers: 0)
        screen.up(point, button: 0, clicks: 1, modifiers: 0)
        XCTAssertNotNil(try flight(screen))
    }
}
#endif
