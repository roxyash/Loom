@testable import LoomDesktop
import LoomCompiler
import LoomCore
import XCTest

final class RowTableTests: XCTestCase {
    private struct Random {
        var state: UInt64

        mutating func next(_ limit: Int) -> Int {
            state = state &* 6364136223846793005 &+ 1442695040888963407
            return Int((state >> 33) % UInt64(limit))
        }

        mutating func pick<T>(_ list: [T]) -> T { list[next(list.count)] }

        mutating func modifiers() -> String {
            var out = ""
            for _ in 0..<next(4) {
                out += pick([".offset(x: 0, y: n0)", ".offset(x: n1, y: 0)", ".scale(row == n2 ? 1.6 : 1)", ".rotation(n0)", ".clip()", ".hidden(b0)", ".opacity(b1 ? 0.5 : 1)",
                             ".animation(0.3)", ".animation(.bouncy)", ".animation(.bouncy)", ".hoverColor(.accent).animation(0.2)", ".background(.accent)", ".shadow(4)", ".blur(b0 ? 3 : 0)",
                             ".zIndex(b1 ? 1 : 0)", ".padding(5)", ".keyframes([\"y\": [0, 40, 0]], duration: 0.4, repeats: b0)", ".onTap {}", ".frame(height: b1 ? 90 : 20)", ".blend(\"multiply\")"])
            }
            return out
        }

        mutating func view(_ depth: Int, _ name: String) -> String {
            guard depth > 0, next(3) > 0 else { return "Image(\"\(name)-\\(row)\").frame(width: \(pick([20, 40])), height: \(pick([15, 30])))" + modifiers() }
            let first = view(depth - 1, name + "a"), second = view(depth - 1, name + "b")
            if next(6) == 0 {
                return "ZStack {\n\(first)\nif b0 {\n\(second)\n} else {\nImage(\"\(name)swap-\\(row)\").frame(width: 30, height: 30)\n}\n}.contentTransition(\"\(pick(["push", "fade", "moveUp"]))\").animation(0.3)" + modifiers()
            }
            if next(5) == 0 { return "if b1 {\n\(first)\n} else {\n\(second)\n}" }
            return pick(["VStack(spacing: 2) {\n\(first)\n\(second)\n}", "ZStack {\n\(first)\n\(second)\n}", "ZStack {\n\(first)\n}", "HStack {\n\(first)\n\(second)\n}"]) + modifiers()
        }
    }

    private let size = CGSize(width: 260, height: 220)

    private func open(_ source: String, least: Int = 12) throws -> Screen {
        let screen = try Screen(document: LoomCompiler.compile(source), title: "", size: size, state: [:])
        screen.emitted = { _, _ in true }
        screen.painter.leastTableRows = least
        screen.clock.uptime = { 0 }
        return screen
    }

    private func painted(_ screen: Screen, _ size: CGSize, time: Double) -> [String] {
        var drawn: [String] = []
        screen.draw { name, canvas, rect in
            let area = canvas.t.area(rect)
            if area.touches(Area(CGRect(origin: .zero, size: size))) { drawn.append("\(name) \(area.left) \(area.top) \(area.right) \(area.bottom) \(canvas.alpha)") }
            return true
        }
        screen.frame(size, scale: 1, time: time)
        drawn.append("wake \(screen.painter.wake.map { "\($0)" } ?? "none")")
        return drawn
    }

    private func scroll(in screen: Screen) -> Element? {
        screen.runtime.root.kind == .scroll ? screen.runtime.root : nil
    }

    private func loop(in screen: Screen) throws -> Element {
        var found: Element?
        screen.runtime.root.forEachDescendant { if found == nil, $0.kind == .forEach { found = $0 } }
        return try XCTUnwrap(found)
    }

    func testRandomListsPaintTheSameAsAWalkOverEveryRow() throws {
        let seeds = ProcessInfo.processInfo.environment["ROW_SEEDS"].flatMap(UInt64.init) ?? 30
        var images = 0, left = 0, scrolled = 0
        for seed in 1...seeds {
            var random = Random(state: seed &* 0x9E37_79B9_7F4A_7C15)
            let list = random.pick(["List(spacing: 0)", "LazyGrid(columns: 3, spacing: 4, cellHeight: 40)", "VStack(spacing: 3)"])
            let sticky = random.next(3) == 0 && list.hasPrefix("List") ? ".sticky(row % 6 == 0)" : ""
            let source = """
            state n0 = 0
            state n1 = 0
            state n2 = 3
            state b0 = false
            state b1 = true
            state count = 60
            on turn() { withAnimation(0.3) { b1 = !b1 } }
            on grow() { withAnimation(0.3) { count = count + 3 } }
            ScrollView {
                \(list) {
                    for row in range(count) key row {
                        ZStack { \(random.view(2, "i")) }.frame(height: 40)\(sticky)
                    }
                }
            }.frame(width: 260, height: 220)
            """
            let quick = try open(source), whole = try open(source, least: .max)
            var time = 0.0, size = size
            for step in 0..<30 {
                let change = random.next(12), value = random.pick([-60, -20, 0, 0, 5, 9, 30, 80]), flag = random.next(2) == 0, offset = CGFloat(random.next(2000)), point = CGPoint(x: random.next(260), y: random.next(220))
                if change == 7, random.next(4) == 0 { size.width = CGFloat(random.pick([200, 260, 320])) }
                for screen in [quick, whole] {
                    switch change {
                    case 0...2: screen.runtime.set("n\(change)", .int(value))
                    case 3, 4: screen.runtime.set("b\(change - 3)", .bool(flag))
                    case 5: scroll(in: screen)?.scrollOffset.y = min(offset, scroll(in: screen)?.maxScrollOffset ?? 0)
                    case 6: screen.move(point, held: false)
                    case 8: XCTAssertTrue(screen.send("turn"))
                    case 9: XCTAssertTrue(screen.send("grow"))
                    case 7: screen.runtime.set("count", .int(value > 0 ? 40 + value : 60))
                    default: break
                    }
                }
                if change == 5, scroll(in: quick)?.scrollOffset.y ?? 0 > 0 { scrolled += 1 }
                time += random.pick([1.0 / 120, 1.0 / 60, 0.05, 0.4])
                let expected = painted(whole, size, time: time), found = painted(quick, size, time: time)
                images += expected.count - 1
                if found != expected {
                    let index = zip(found, expected).enumerated().first { $0.element.0 != $0.element.1 }?.offset ?? min(found.count, expected.count)
                    return XCTFail("seed \(seed) step \(step): \(found.dropFirst(index).first ?? "nothing") instead of \(expected.dropFirst(index).first ?? "nothing")\n\(source)")
                }
                guard case let .rows(table) = quick.painter.look(try loop(in: quick)).kept else { continue }
                let below = Double((scroll(in: quick)?.scrollOffset.y ?? 0) + size.height + 60)
                left += table.rows.count { $0.stays && $0.area.top > below }
            }
        }
        XCTAssertGreaterThan(scrolled, 20)
        XCTAssertGreaterThan(images, 10000)
        XCTAssertGreaterThan(left, 1000)
    }

    private static let stickers = """
    state pressed = -1
    ScrollView {
        LazyGrid(columns: 5, spacing: 4, cellHeight: 40) {
            for row in range(400) key row { ZStack { Media("s-\\(row)").frame(width: 30, height: 30) }.fillWidth().fillHeight().scale(pressed == row ? 1.3 : 1).animation(.bouncy) }
        }
    }.frame(width: 260, height: 220)
    """

    func testAFrameAndAPointerSearchLeaveRowsOutsideTheWindowAlone() throws {
        let screen = try open(Self.stickers)
        for step in 0..<3 { _ = painted(screen, size, time: Double(step) / 60) }
        let rows = try loop(in: screen).children.compactMap(\.children.first), far = try XCTUnwrap(rows.last), near = try XCTUnwrap(rows.first)
        XCTAssertGreaterThan(far.frame.minY, 260)
        (far.renderObject, near.renderObject) = (nil, nil)
        let drawn = painted(screen, size, time: 0.1).count
        XCTAssertNil(far.renderObject)
        XCTAssertGreaterThanOrEqual(drawn, 25)
        near.renderObject = nil
        XCTAssertEqual(screen.hit(CGPoint(x: 20, y: 60)) { $0.kind == .media }?.element.parent === rows[5], true)
        XCTAssertNil(near.renderObject)
        XCTAssertNil(far.renderObject)
    }

    func testACellIsNotWalkedAgainToPaintItsPicture() throws {
        let screen = try open(Self.stickers)
        for step in 0..<3 { _ = painted(screen, size, time: Double(step) / 60) }
        let cell = try XCTUnwrap(try loop(in: screen).children[6].children.first), picture = try XCTUnwrap(cell.children.first)
        (cell.renderObject, picture.renderObject) = (nil, nil)
        let still = painted(screen, size, time: 0.1)
        XCTAssertTrue(still.contains { $0.hasPrefix("s-6 ") })
        XCTAssertNil(cell.renderObject)
        XCTAssertNil(picture.renderObject)
        screen.runtime.set("pressed", .int(6))
        _ = painted(screen, size, time: 0.2)
        XCTAssertNotNil(cell.renderObject)
        XCTAssertNotEqual(still.first { $0.hasPrefix("s-6 ") }, painted(screen, size, time: 0.3).first { $0.hasPrefix("s-6 ") })
    }

    private func shot(_ source: String, least: Int) throws -> Data {
        let file = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString + ".png")
        defer { try? FileManager.default.removeItem(at: file) }
        XCTAssertTrue(try Desktop.run(open(source, least: least), Options(["rows.loom", "--shot", file.path])))
        return try Data(contentsOf: file)
    }

    func testRandomRowsLookTheSameAsAWalkOverEveryRow() throws {
        var pictures = Set<Data>()
        for seed in 1...24 as ClosedRange<UInt64> {
            var random = Random(state: seed &* 0x9E37_79B9_7F4A_7C15)
            func box(_ depth: Int) -> String {
                guard depth > 0 else { return random.pick(["Text(\"row \\(row)\")", "Rect().fill(.accent).frame(width: 20, height: 12)", "Circle().fill(.secondary).frame(width: 14, height: 14)", "Divider()"]) }
                let inside = "\(box(depth - 1))\n\(box(random.next(depth)))"
                let kind = random.pick(["VStack(spacing: 2)", "HStack(spacing: 5)", "ZStack"])
                let look = random.pick(["", ".background(.accent)", ".background(.accent).cornerRadius(7)", ".background(\"#33669980\").cornerRadius(topLeading: 9)", ".padding(3)", ".padding(4).border(.red, width: 1)", ".opacity(0.6)", ".scale(0.8)", ".offset(x: 9, y: 3).background(.accent)", ".clip()"])
                return "\(kind) {\n\(inside)\n}\(look)"
            }
            let source = "ScrollView { List(spacing: 1) { for row in range(40) key row {\n\(box(3))\n} } }.frame(width: 260, height: 220)"
            let whole = try shot(source, least: .max)
            XCTAssertEqual(try shot(source, least: 12), whole, source)
            pictures.insert(whole)
        }
        XCTAssertGreaterThan(pictures.count, 20)
    }

    func testAListGetsATableOnlyWhenItStaysForASecondFrame() throws {
        let screen = try open(Self.stickers)
        func hasTable() throws -> Bool {
            if case .rows = screen.painter.look(try loop(in: screen)).kept { return true }
            return false
        }
        for step in 0..<4 {
            screen.repaint(dark: step % 2 == 0)
            _ = painted(screen, size, time: Double(step) / 60)
            XCTAssertFalse(try hasTable())
        }
        _ = painted(screen, size, time: 0.1)
        XCTAssertTrue(try hasTable())
    }

    func testAListThatFillsTheWindowAndChangesEveryFrameKeepsItsOldTable() throws {
        let screen = try open("state n = 0\nVStack(spacing: 0) { for row in range(16) key row { Text(\"\\(row) \\(n)\").clip().frame(height: 12) } }")
        var tables: [ObjectIdentifier] = []
        for step in 0..<20 {
            if step > 2 { screen.runtime.set("n", .int(step)) }
            _ = painted(screen, size, time: Double(step) / 60)
            if case let .rows(table) = screen.painter.look(try loop(in: screen)).kept { tables.append(ObjectIdentifier(table)) }
        }
        XCTAssertGreaterThan(tables.count, 15)
        XCTAssertLessThan(Set(tables).count, 5)
    }

    func testAPressOutsideTheWindowKeepsItsTimeUntilItIsScrolledIn() throws {
        let quick = try open(Self.stickers), whole = try open(Self.stickers, least: .max)
        var frames: [[[String]]] = [[], []]
        for (index, screen) in [quick, whole].enumerated() {
            for step in 0..<40 {
                if step == 5 { screen.runtime.set("pressed", .int(32)) }
                if step == 12 { scroll(in: screen)?.scrollOffset.y = 200 }
                frames[index].append(painted(screen, size, time: Double(step) / 60))
            }
        }
        XCTAssertEqual(frames[0], frames[1])
        XCTAssertNotEqual(frames[0][12], frames[0][16])
    }

    func testMotionsOfRowsThatLeftTheListAreForgotten() throws {
        let screen = try open(Self.stickers)
        var most = 0
        for step in 0..<200 {
            if step % 2 == 0 { scroll(in: screen)?.scrollOffset.y = CGFloat(step * 15) }
            _ = painted(screen, size, time: Double(step) / 60)
            most = max(most, screen.painter.animations.count)
            XCTAssertLessThanOrEqual(screen.painter.animations.count, 2 * (try loop(in: screen).children.count))
        }
        XCTAssertGreaterThan(most, 25)
    }
}
