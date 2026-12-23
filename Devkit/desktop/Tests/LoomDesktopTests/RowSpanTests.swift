import CLoomHost
import Foundation
import LoomCompiler
import LoomCore
import XCTest
@testable import LoomDesktop

final class RowSpanTests: XCTestCase {
    private let size = CGSize(width: 240, height: 260)

    private func source(_ row: String) -> String {
        """
        state rows = range(60)
        state count = 1
        state wide = false
        ScrollView { List(spacing: 6) { for i in rows key i { \(row) } } }.id("scroll").fillWidth().fillHeight()
        """
    }

    private static let chat = """
    HStack(spacing: 6) {
        Circle().gradient(colors: ["#ff8800", "#3366ff"], angle: 90).frame(width: 24, height: 24)
        VStack(spacing: 4, alignment: .leading) {
            Text("Row \\(i) of the list").font(size: 14)
            HStack(spacing: 4) {
                for k in range(3) key k {
                    Text("\\(k + count)").font(size: 12).keyframes(scale: [1, 1.5, 1], duration: 0.4, restart: count).padding(h: 6, v: 2).background("#cce0ff").cornerRadius(9)
                }
            }
        }.padding(8).background("#ffffff").cornerRadius(12).shadow(color: .black, radius: 3, y: 1, opacity: 0.3)
    }.padding(4)
    """

    private func screen(_ source: String, passes: Bool = true) throws -> Screen {
        let screen = try Screen(document: LoomCompiler.compile(source), title: "", size: size, state: [:])
        screen.painter.passesRows = passes
        screen.clock.uptime = { 0 }
        return screen
    }

    private static var captured: (screen: Screen, time: Double)?

    private func picture(_ screen: Screen, at time: Double) throws -> Data {
        let file = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString + ".png")
        defer { try? FileManager.default.removeItem(at: file) }
        Self.captured = (screen, time)
        defer { Self.captured = nil }
        let isSaved = loom_host_capture(file.path, Float(size.width), Float(size.height), 1, { width, height, scale, _ in
            guard let shown = RowSpanTests.captured else { return }
            shown.screen.frame(CGSize(width: Double(width), height: Double(height)), scale: Double(scale), time: shown.time)
        }, { _, _, _, _, _, _ in }, { _, _, _, _, _ in }, { _, _, _ in }, { _ in false })
        XCTAssertTrue(isSaved)
        return try Data(contentsOf: file)
    }

    func testRowsOutsideTheWindowAreLeftOutOfTheSamePictures() throws {
        let rows = [
            (Self.chat, true),
            ("if i % 5 == 0 { Text(\"Day \\(i / 5)\").padding(4).background(\"#ffeeaa\").sticky() }\n" + Self.chat, true),
            ("Rect().fill(\"#0088ff\").frame(width: 80, height: 30).shadow(color: .black, radius: 24, y: 40, opacity: 1)", true),
            ("ZStack { Rect().fill(\"#ff0000\").frame(width: 60, height: 400) }.frame(width: 60, height: 20)", true),
            ("Rect().fill(\"#00aa00\").frame(width: 60, height: 30).offset(x: 0, y: 200)", false),
            ("Rect().fill(\"#00aa00\").frame(width: 120, height: 30).rotation(80)", false),
        ]
        for (row, isBounded) in rows {
            let whole = try screen(source(row), passes: false), some = try screen(source(row))
            var passed = 0
            for frame in 0..<36 {
                for screen in [whole, some] {
                    if frame == 9 { screen.change(0) { $0.set("count", .int(2)) } }
                    if frame == 22 { screen.change(0.2) { $0.set("rows", .list((3..<63).map { .int($0) })) } }
                    screen.scroll(CGPoint(x: 100, y: 100), dx: 0, dy: frame < 20 ? -43 : 29, precise: true)
                }
                let time = Double(frame) / 30
                XCTAssertEqual(try picture(whole, at: time), try picture(some, at: time), "\(row), frame \(frame)")
                XCTAssertEqual(whole.painter.passedRows, 0)
                passed += some.painter.passedRows
            }
            XCTAssertEqual(passed > 0, isBounded, row)
        }
    }

    private func frames(passes: Bool) throws -> (wakes: [String], passed: Int) {
        let screen = try screen(source(Self.chat), passes: passes)
        var wakes: [String] = [], passed = 0
        for frame in 0..<240 {
            if frame == 20 { screen.change(0) { $0.set("count", .int(2)) } }
            if frame == 150 { screen.change(0.2) { $0.set("rows", .list((3..<63).map { .int($0) })) } }
            if frame % 3 == 0 { screen.scroll(CGPoint(x: 100, y: 100), dx: 0, dy: frame < 120 ? -31 : 23, precise: true) }
            screen.frame(size, scale: 1, time: Double(frame) / 60)
            wakes.append("\(screen.painter.wake.map { "\($0)" } ?? "still")")
            passed += screen.painter.passedRows
        }
        return (wakes, passed)
    }

    func testMotionsOfRowsThatWereLeftOutNeitherStopNorStartAgain() throws {
        let all = try frames(passes: false), some = try frames(passes: true)
        XCTAssertEqual(all.wakes, some.wakes)
        XCTAssertEqual(all.passed, 0)
        XCTAssertGreaterThan(some.passed, 100)
    }

    func testAChangeInARowIsSurveyedAgain() throws {
        let screen = try screen(source("Rect().fill(\"#0088ff\").frame(width: 60, height: wide ? 90 : 30)"))
        screen.frame(size, scale: 1, time: 0)
        func rows() -> [Element] {
            var found: [Element] = []
            screen.runtime.root.forEachDescendant { if $0.kind == .rect { found.append($0) } }
            return found
        }
        let row = try XCTUnwrap(rows().first?.parent)
        let span = try XCTUnwrap(screen.painter.look(row).span)
        XCTAssertEqual(span.area.height, 30)
        screen.frame(size, scale: 1, time: 0.1)
        XCTAssertTrue(screen.painter.look(row).span === span)
        screen.change(0) { $0.set("wide", .bool(true)) }
        screen.frame(size, scale: 1, time: 0.2)
        XCTAssertEqual(screen.painter.look(try XCTUnwrap(rows().first?.parent)).span?.area.height, 90)
    }

    func testThePointerAndThePainterBothSeeAChange() throws {
        let row = "ZStack(alignment: .topLeading) { VStack(spacing: 0) { Rect().fill(\"#0088ff\").frame(width: 60, height: wide ? 90 : 30).id(\"box\\(i)\").onTap {} }.clip() }"
        for asksFirst in [true, false] {
            let screen = try screen(source(row))
            func span() throws -> RowSpan? {
                let list = try XCTUnwrap(Self.first(screen.runtime.root) { $0.isLazy })
                return screen.painter.look(try XCTUnwrap(list.children.first)).span
            }
            func hit(_ y: Double) -> String? { screen.hit(CGPoint(x: 20, y: y)) { $0.kind == .rect }?.element.style.id }
            for turn in 0..<3 {
                let isWide = turn == 1
                screen.change(0) { $0.set("wide", .bool(isWide)) }
                if asksFirst { _ = screen.runtime.flush() }
                if asksFirst { _ = hit(80) }
                screen.frame(size, scale: 1, time: Double(turn) / 10)
                XCTAssertEqual(try span()?.area.height, isWide ? 90 : 30)
                XCTAssertEqual(hit(80), isWide ? "box0" : "box2")
                screen.frame(size, scale: 1, time: Double(turn) / 10 + 0.05)
                XCTAssertEqual(try span()?.area.height, isWide ? 90 : 30)
            }
        }
    }

    private static func first(_ e: Element, _ match: (Element) -> Bool) -> Element? {
        if match(e) { return e }
        for child in e.children { if let found = first(child, match) { return found } }
        return nil
    }
}
