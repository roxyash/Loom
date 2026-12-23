import CLoomHost
import LoomCompiler
import LoomCore
import XCTest
@testable import LoomDesktop

final class RowPictureTests: XCTestCase {
    private static var screen: Screen?
    private static var script: [(Screen) -> Void] = []
    private static var last = 0
    private let size = CGSize(width: 240, height: 200)

    private static let source = """
    state query = ""
    state tick = 0
    state rows = []
    VStack(spacing: 0) {
        Text("\\(tick)").font(size: 12).frame(height: 14)
        ScrollView {
            List(spacing: 0) {
                for r, i in rows key r.id {
                    if i == 0 { Text("HEAD").font(size: 10).background(.surface).fillWidth().sticky() }
                    HStack(spacing: 6) {
                        Circle().gradient(colors: ["#ff0000", "#0000ff"], angle: 90).frame(width: 16, height: 16)
                        Text(spans: contains(r.name, query) && query != "" ? [["text": r.name, "color": "accent"]] : [["text": r.name]]).font(size: 12).lineLimit(1)
                    }.padding(h: 8, v: 4).fillWidth().hoverColor("#dddddd").onTap { tick = tick + 100 }.id("row\\(r.id)")
                }
            }
        }.grow()
    }.background(.background)
    """

    private func open() throws -> Screen {
        let rows = (0..<60).map { Value.record(["id": .int($0), "name": .string("Row \($0) \($0 % 3 == 0 ? "station" : "plaza")")]) }
        return try Screen(document: try LoomCompiler.compile(Self.source), title: "", size: size, state: ["rows": .list(rows)])
    }

    private func picture(after steps: Int, replays: Bool) throws -> (image: Data, replayed: Int) {
        let image = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString + ".png")
        defer {
            Self.screen = nil
            try? FileManager.default.removeItem(at: image)
        }
        let screen = try open()
        screen.painter.replaysRows = replays
        (Self.screen, Self.last) = (screen, steps)
        let captured = loom_host_capture(image.path, Float(size.width), Float(size.height), 1, { width, height, scale, time in
            RowPictureTests.screen?.frame(CGSize(width: Double(width), height: Double(height)), scale: Double(scale), time: time)
        }, { _, _, _, _, _, _ in }, { _, _, _, _, _ in }, { _, _, _ in }, { index in
            guard index < RowPictureTests.last, let screen = RowPictureTests.screen else { return false }
            RowPictureTests.script[Int(index)](screen)
            return true
        })
        XCTAssertTrue(captured)
        return (try Data(contentsOf: image), screen.painter.replayedRows)
    }

    private static func tick(_ screen: Screen) { screen.change(0) { $0.set("tick", .int(($0.value(of: "tick")?.asInt ?? 0) + 1)) } }

    func testReplayedRowsLookLikeDrawnOnes() throws {
        let tick = Self.tick
        func scroll(_ dy: Double) -> (Screen) -> Void { { _ = $0.scroll(CGPoint(x: 100, y: 100), dx: 0, dy: dy, precise: true) } }
        func query(_ text: String) -> (Screen) -> Void { { screen in screen.change(0) { $0.set("query", .string(text)) } } }
        func rename(_ index: Int, _ name: String) -> (Screen) -> Void {
            { screen in screen.change(0) { _ = $0.applyListOps("rows", [.patch(key: .int(index), fields: ["name": .string(name)], at: index)]) } }
        }
        Self.script = [
            tick, tick, query("station"), tick, scroll(-37), tick, rename(3, "changed"), tick, { $0.move(CGPoint(x: 60, y: 90), held: false) }, tick,
            { $0.move(CGPoint(x: 60, y: 5), held: false) }, rename(4, "again"), { $0.move(CGPoint(x: 60, y: 70), held: false) }, { $0.exit() }, tick,
            { $0.repaint(dark: true) }, tick, scroll(-300), tick, query(""), tick, rename(12, "last"), tick,
            { $0.shake("row3", silent: true) }, tick, tick,
            { screen in screen.change(0.2) { _ = $0.applyListOps("rows", [.remove(key: .int(1), at: 1)]) } }, tick, tick,
        ]
        for steps in 0...Self.script.count {
            let replayed = try picture(after: steps, replays: true), drawn = try picture(after: steps, replays: false)
            XCTAssertEqual(replayed.image, drawn.image, "step \(steps)")
            XCTAssertEqual(drawn.replayed, 0)
        }
    }

    func testOnlyTheChangedRowIsDrawnAgain() throws {
        Self.script = [Self.tick, Self.tick]
        let still = try picture(after: 1, replays: true).replayed
        let rows = try picture(after: 2, replays: true).replayed - still
        XCTAssertGreaterThan(rows, 6)
        Self.script[1] = { screen in screen.change(0) { _ = $0.applyListOps("rows", [.patch(key: .int(3), fields: ["name": .string("changed")], at: 3)]) } }
        XCTAssertEqual(try picture(after: 2, replays: true).replayed - still, rows - 1)
    }

    func testRowsUnderAPinnedHeaderAreReplayed() throws {
        Self.script = [{ _ = $0.scroll(CGPoint(x: 100, y: 100), dx: 0, dy: -60, precise: true) }, Self.tick, Self.tick, Self.tick]
        let before = try picture(after: 3, replays: true).replayed
        XCTAssertGreaterThan(try picture(after: 4, replays: true).replayed - before, 5)
    }
}
