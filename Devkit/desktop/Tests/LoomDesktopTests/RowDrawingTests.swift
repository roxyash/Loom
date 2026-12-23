@testable import LoomDesktop
import LoomCompiler
import LoomCore
import XCTest

final class RowDrawingTests: XCTestCase {
    private let size = CGSize(width: 200, height: 240)

    private let chat = """
    import scroll
    state lines = 1
    state tint = "red"
    state shown = true
    state last = 30
    state wide = false
    VStack(spacing: 0) {
        HStack(spacing: 0) {
            Rect().fill(.blue).frame(width: 20, height: 20).onTap { lines = lines + 1 }
            Rect().fill(.green).frame(width: 20, height: 20).onTap { tint = "blue" }
            Rect().fill(.red).frame(width: 20, height: 20).onTap { shown = false }
            Rect().fill(.gray).frame(width: 20, height: 20).onTap { last = last + 1 }
            Rect().fill(.black).frame(width: 20, height: 20).onTap { wide = true }
            for step in [37.5, 160, -21.25, -90] key step { Rect().fill(.orange).frame(width: 20, height: 20).onTap { scroll.by("rows", step, false) } }
        }
        ScrollView {
            List(spacing: 2) {
                for i in range(last) key i {
                    HStack(spacing: 4, alignment: .top) {
                        Circle().gradient(colors: ["#ff0000", "#0000ff"], angle: 90).frame(width: 18, height: 18)
                        VStack(spacing: 2, alignment: .leading) {
                            Text("Row \\(i)").font(size: 12, weight: "semibold").color(tint)
                            for n in range(i % 3 == 0 ? lines : 1) key n { Text("line \\(n) with `code` and a [link](https://a.b)").markdown(.rich).font(size: 11) }
                            if shown { ZStack { Rect().fill(tint).fillWidth().fillHeight(); Text("clip").font(size: 9) }.frame(width: 40, height: 14).cornerRadius(5).clip() }
                            Text("\\(lines)").font(size: 10).contentTransition("pushNumeric")
                            if i % 4 == 1 { Rect().fill(.green).frame(width: 12, height: 12).keyframes(scale: [1, 1.5, 1], duration: 0.2, restart: lines) }
                            if i % 4 == 2 { Rect().fill(tint).frame(width: wide ? 90 : 30, height: 6).animation(duration: 0.2) }
                            if i % 5 == 4 { Path("M0 0 L20 0 L10 8 Z").fill(.blue).frame(width: 20, height: 8) }
                            if i % 5 == 3 { Text("secret").font(size: 11).opacity(0.5) }
                        }.padding(h: 6, v: 4).background(.card).cornerRadius(8)
                    }.padding(h: 4)
                }
            }
        }.grow().fillWidth().id("rows")
    }.fillWidth().fillHeight()
    """

    private func shot(_ source: String, _ steps: [String], keepsRows: Bool, scale: Double = 1) throws -> (picture: Data, replayed: Int) {
        let screen = try Screen(document: LoomCompiler.compile(source), title: "", size: size, state: [:])
        screen.clock.uptime = { 0 }
        screen.painter.keepsRows = keepsRows
        let file = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString + ".png")
        defer { try? FileManager.default.removeItem(at: file) }
        XCTAssertTrue(try Desktop.run(screen, Options(["rows.loom", "--size", "200x240", "--scale", "\(scale)"] + steps + ["--shot", file.path])))
        return (try Data(contentsOf: file), screen.painter.replayedRows)
    }

    private func check(_ steps: [String], scale: Double = 1, line: UInt = #line) throws {
        let steps = steps + ["--wait", "0.7", "--wait", "1.5"]
        let kept = try shot(chat, steps, keepsRows: true, scale: scale), drawn = try shot(chat, steps, keepsRows: false, scale: scale)
        XCTAssertEqual(kept.picture, drawn.picture, "\(steps) at \(scale)", line: line)
        XCTAssertGreaterThan(kept.replayed, 0, line: line)
        XCTAssertEqual(drawn.replayed, 0, line: line)
    }

    private func press(_ index: Int) -> [String] { ["--click", "\(index * 20 + 10),10"] }

    func testScrolledRowsLookLikeRowsDrawnAgain() throws {
        for scale in [1, 1.5, 2] {
            try check(press(5) + press(5) + press(6) + press(7), scale: scale)
        }
    }

    func testARowThatChangedIsDrawnAgain() throws {
        for button in 0..<5 {
            try check(press(5) + press(7) + press(button))
            try check(press(5) + press(button) + ["--wait", "0.05"] + press(7), scale: 2)
        }
    }

    func testRowsOutsideTheWindowAskForFramesOnlyWhileTheyPlay() throws {
        for (modifiers, asks) in [("duration: 0.2).speed(0)", false), ("duration: 0.2)", false), ("duration: 0.2, repeat: true)", true)] {
            let screen = try Screen(document: LoomCompiler.compile("""
            ScrollView { List(spacing: 0) { for i in range(6) key i {
                HStack { Text("row"); if i == 4 { Rect().fill(.red).frame(width: 20, height: 20).keyframes(scale: [1, 1.5, 1], \(modifiers) } }.frame(height: 80)
            } } }.fillWidth().fillHeight()
            """), title: "", size: size, state: [:])
            screen.clock.uptime = { 0 }
            let file = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString + ".png")
            defer { try? FileManager.default.removeItem(at: file) }
            XCTAssertTrue(try Desktop.run(screen, Options(["rows.loom", "--size", "200x240"] + (0..<12).flatMap { _ in ["--wait", "0.1"] } + ["--shot", file.path])))
            XCTAssertGreaterThan(screen.painter.replayedRows, 0)
            XCTAssertEqual(screen.painter.wake != nil, asks, modifiers)
        }
    }

    func testARowThatChangesOnEveryFrameIsSeldomRecorded() {
        var pace = RowPace(), recorded: [Int] = []
        for turn in 1...100 where pace.records(at: turn) { recorded.append(turn) }
        XCTAssertEqual(recorded, [1, 4, 9, 18, 35, 68])
        pace.use()
        XCTAssertTrue(pace.records(at: 101))
        pace.use()
        XCTAssertTrue(pace.records(at: 102))
        pace.use()
        pace.rest(from: 110)
        XCTAssertTrue(pace.waits(at: 113))
        XCTAssertFalse(pace.waits(at: 114))
    }

    func testRandomStepsLookLikeRowsDrawnAgain() throws {
        var random = Dust.Random(7, 1)
        for _ in 0..<24 {
            var steps = press(5)
            for _ in 0..<10 {
                steps += random.next() < 0.2 ? ["--wait", "0.1"] : press(Int(random.next() * 9))
            }
            try check(steps, scale: random.next() < 0.5 ? 1 : 2)
        }
    }
}
