@testable import LoomDesktop
import LoomCompiler
import LoomCore
import XCTest

final class RowTableTests: XCTestCase {
    private struct Random {
        var state: UInt64

        init(_ seed: UInt64) { state = seed &* 0x9E37_79B9_7F4A_7C15 }

        mutating func next(_ limit: Int) -> Int {
            state = state &* 6364136223846793005 &+ 1442695040888963407
            return Int((state >> 33) % UInt64(limit))
        }

        mutating func pick<T>(_ list: [T]) -> T { list[next(list.count)] }

        mutating func styles() -> String {
            (0..<next(4)).map { _ in
                pick([".offset(x: 0, y: n0)", ".offset(x: n1, y: 0)", ".scale(row == n2 ? 1.6 : 1)", ".rotation(n0)", ".clip()", ".hidden(b0)", ".opacity(b1 ? 0.5 : 1)", ".animation(0.3)",
                      ".animation(.bouncy)", ".hoverColor(.accent).animation(0.2)", ".background(.accent)", ".shadow(4)", ".shadow(color: .black, radius: 20, y: n0, opacity: 0.5)", ".blur(b0 ? 3 : 0)",
                      ".zIndex(b1 ? 1 : 0)", ".padding(5)", ".keyframes([\"y\": [0, 40, 0]], duration: 0.4, repeats: b0)", ".onTap {}", ".frame(height: b1 ? 90 : 20)", ".blend(\"multiply\")"])
            }.joined()
        }

        mutating func view(_ depth: Int, _ name: String) -> String {
            guard depth > 0, next(3) > 0 else { return "Image(\"\(name)-\\(row)\").frame(width: \(pick([20, 40])), height: \(pick([15, 30])))" + styles() }
            let first = view(depth - 1, name + "a"), second = view(depth - 1, name + "b")
            if next(6) == 0 {
                return "ZStack {\n\(first)\nif b0 {\n\(second)\n} else {\nImage(\"\(name)swap-\\(row)\").frame(width: 30, height: 30)\n}\n}.contentTransition(\"\(pick(["push", "fade", "moveUp"]))\").animation(0.3)" + styles()
            }
            if next(5) == 0 { return "if b1 {\n\(first)\n} else {\n\(second)\n}" }
            return pick(["VStack(spacing: 2) {\n\(first)\n\(second)\n}", "ZStack {\n\(first)\n\(second)\n}", "ZStack {\n\(first)\n}", "HStack {\n\(first)\n\(second)\n}", "ViewThatFits {\n\(first)\n\(second)\n}"]) + styles()
        }

        mutating func box(_ depth: Int) -> String {
            guard depth > 0 else { return pick(["Text(\"row \\(row)\")", "Rect().fill(.accent).frame(width: 20, height: 12)", "Circle().fill(.secondary).frame(width: 14, height: 14)", "Divider()"]) }
            let inside = "\(box(depth - 1))\n\(box(next(depth)))", kind = pick(["VStack(spacing: 2)", "HStack(spacing: 5)", "ZStack"])
            return "\(kind) {\n\(inside)\n}" + pick(["", ".background(.accent).cornerRadius(7)", ".background(\"#33669980\").cornerRadius(topLeading: 9)", ".padding(4).border(.red, width: 1)", ".opacity(0.6)",
                                                    ".scale(0.8)", ".rotation(20)", ".rotation(8).opacity(0.5)", ".offset(x: 9, y: 70).background(.accent)", ".clip()", ".blur(4)",
                                                    ".background(.accent).shadow(color: .black, radius: 30, y: -90, opacity: 0.5)", ".shadow(color: .red, radius: 12, x: 5, path: false)"])
        }
    }

    private let size = CGSize(width: 260, height: 220)

    private func open(_ source: String, whole: Bool = false) throws -> Screen {
        let screen = try Screen(document: LoomCompiler.compile(source), title: "", size: size, state: [:])
        screen.emitted = { _, _ in true }
        if whole { screen.painter.fewestRows = .max }
        screen.clock.uptime = { 0 }
        return screen
    }

    private func shot(_ source: String, _ steps: [String] = [], whole: Bool = false) throws -> Data {
        let file = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString + ".png")
        defer { try? FileManager.default.removeItem(at: file) }
        XCTAssertTrue(try Desktop.run(open(source, whole: whole), Options(["rows.loom", "--size", "260x220", "--scale", "1", "--shot", file.path] + steps)))
        return try Data(contentsOf: file)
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

    private func loop(in screen: Screen) throws -> Element {
        var found: Element?
        screen.runtime.root.forEachDescendant { if found == nil, $0.kind == .forEach { found = $0 } }
        return try XCTUnwrap(found)
    }

    func testRandomListsPaintTheSameAsAWalkOverEveryRow() throws {
        let seeds = ProcessInfo.processInfo.environment["ROW_SEEDS"].flatMap(UInt64.init) ?? 30
        var images = 0, left = 0, scrolled = 0
        for seed in 1...seeds {
            _ = try shot("Rect()")
            var random = Random(seed)
            let list = random.pick(["List(spacing: 0)", "LazyGrid(columns: 3, spacing: 4, cellHeight: 40)", "VStack(spacing: 3)"])
            let sticky = random.next(3) == 0 && list.hasPrefix("List") ? ".sticky(row % 6 == 0)" : ""
            let source = """
            state n0 = 0
            state n1 = 0
            state n2 = 3
            state b0 = false
            state b1 = true
            state count = 60
            ScrollView { \(list) { for row in range(count) key row { ZStack { \(random.view(2, "i")) }.frame(height: 40)\(sticky) } } }.frame(width: 260, height: 220)
            """
            let quick = try open(source), whole = try open(source, whole: true)
            var time = 0.0, size = size
            for step in 0..<30 {
                let change = random.next(9), value = random.pick([-60, -20, 0, 0, 5, 9, 30, 80]), flag = random.next(2) == 0
                let offset = CGFloat(random.next(2000)), point = CGPoint(x: random.next(260), y: random.next(220))
                if change == 7, random.next(4) == 0 { size.width = CGFloat(random.pick([200, 260, 320])) }
                for screen in [quick, whole] {
                    let scroll = try XCTUnwrap(screen.runtime.root)
                    switch change {
                    case 0...2: screen.runtime.set("n\(change)", .int(value))
                    case 3, 4: screen.runtime.set("b\(change - 3)", .bool(flag))
                    case 5: scroll.scrollOffset.y = min(offset, scroll.maxScrollOffset)
                    case 6: screen.move(point, held: false)
                    case 7: screen.runtime.set("count", .int(value > 0 ? 40 + value : 60))
                    default: break
                    }
                }
                if change == 5, quick.runtime.root.scrollOffset.y > 0 { scrolled += 1 }
                time += random.pick([1.0 / 120, 1.0 / 60, 0.05, 0.4])
                let expected = painted(whole, size, time: time), found = painted(quick, size, time: time)
                images += expected.count - 1
                if found != expected {
                    let index = zip(found, expected).enumerated().first { $0.element.0 != $0.element.1 }?.offset ?? min(found.count, expected.count)
                    return XCTFail("seed \(seed) step \(step): \(found.dropFirst(index).first ?? "nothing") instead of \(expected.dropFirst(index).first ?? "nothing")\n\(source)")
                }
                let below = Double(quick.runtime.root.scrollOffset.y + size.height)
                left += quick.painter.rowTable(of: try loop(in: quick))?.rows.count { Double($0.painted?.minY ?? 0) > below } ?? 0
            }
        }
        XCTAssertGreaterThan(scrolled, 20)
        XCTAssertGreaterThan(images, 10000)
        XCTAssertGreaterThan(left, 1000)
    }

    func testRandomRowsLookTheSameAsAWalkOverEveryRow() throws {
        let seeds = ProcessInfo.processInfo.environment["ROW_SHOTS"].flatMap(UInt64.init) ?? 24
        var pictures = Set<Data>()
        for seed in 1...seeds {
            var random = Random(seed)
            let source = "ScrollView { List(spacing: 1) { for row in range(40) key row {\n\(random.box(3))\n} } }.frame(width: 260, height: 220)"
            let steps = seed % 2 == 0 ? ["--scroll", "100,100,0,-\(100 + random.next(400))", "--wait", "0.1"] : []
            let expected = try shot(source, steps, whole: true)
            XCTAssertEqual(try shot(source, steps), expected, "seed \(seed)\n\(source)")
            pictures.insert(expected)
        }
        XCTAssertGreaterThan(pictures.count, Int(seeds) * 3 / 4)
    }

    func testAShadowReachesIntoTheWindowFromARowOutsideIt() throws {
        func page(_ shadow: String) -> String {
            "ScrollView { VStack(spacing: 0) { for row in range(12) key row { ZStack { Rect().frame(width: 80, height: 20) }.background(.white).frame(height: row == 0 ? 300 : 40)\(shadow) } } }.frame(width: 260, height: 220)"
        }
        for shadow in ["color: .black, radius: 30, y: -100, opacity: 1", "color: .black, radius: 30, y: -100, opacity: 1, path: false", "color: .black, radius: 60, y: -20, opacity: 1"] {
            let source = page(".shadow(\(shadow))"), found = try shot(source)
            XCTAssertEqual(found, try shot(source, whole: true))
            XCTAssertNotEqual(found, try shot(page("")))
        }
    }

    func testAPinnedRowStaysPaintedAndFoundWhileItsPlaceIsOutsideTheWindow() throws {
        let screen = try open("""
        ScrollView { List(spacing: 0) { for row in range(40) key row { ZStack { Image("i-\\(row)").frame(width: 30, height: 30) }.frame(width: 260, height: 40).sticky(row % 20 == 0) } } }.frame(width: 260, height: 220)
        """)
        _ = painted(screen, size, time: 0)
        screen.runtime.root.scrollOffset.y = 400
        let drawn = painted(screen, size, time: 0.1), pinned = try loop(in: screen).children[0].children.first
        XCTAssertTrue(drawn.contains { $0.hasPrefix("i-0 ") })
        XCTAssertFalse(drawn.contains { $0.hasPrefix("i-1 ") })
        XCTAssertTrue(screen.hit(CGPoint(x: 130, y: 20)) { $0.kind == .image }?.element.parent === pinned)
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
        XCTAssertGreaterThan(far.frame.minY, 280)
        (far.renderObject, near.renderObject) = (nil, nil)
        XCTAssertGreaterThanOrEqual(painted(screen, size, time: 0.1).count, 25)
        XCTAssertNil(far.renderObject)
        near.renderObject = nil
        XCTAssertTrue(screen.hit(CGPoint(x: 20, y: 60)) { $0.kind == .media }?.element.parent === rows[5])
        XCTAssertNil(near.renderObject)
    }

    private func sameFrames(_ source: String, _ act: (_ screen: Screen, _ step: Int) -> Void) throws -> [[String]] {
        let frames = try [false, true].map { whole in
            let screen = try open(source, whole: whole)
            return (0..<50).map { step in
                act(screen, step)
                return painted(screen, size, time: Double(step) / 60)
            }
        }
        XCTAssertEqual(frames[0], frames[1])
        return frames[0]
    }

    func testAnAnimationStartedOutsideTheWindowIsUnderWayWhenItIsScrolledIn() throws {
        let frames = try sameFrames(Self.stickers) { screen, step in
            guard let rows = try? loop(in: screen).children, let last = rows.last?.children.first else { return }
            if step == 5 { screen.runtime.set("pressed", .int(rows.count - 1)) }
            if step == 12 {
                XCTAssertGreaterThan(last.frame.minY, 280)
                screen.runtime.root.scrollOffset.y = last.frame.minY - 100
            }
        }
        XCTAssertNotEqual(frames[12], frames[16])
    }

    func testARowOutsideTheWindowAnimatesWhenItIsNoLongerHovered() throws {
        let source = """
        ScrollView { List(spacing: 0) { for row in range(40) key row {
            ZStack { Image("i-\\(row)").frame(width: 30, height: 30) }.frame(width: 260, height: 40).hoverColor(row == 0 ? .accent : .clear).animation(duration: 0.1)
        } } }.frame(width: 260, height: 220)
        """
        let frames = try sameFrames(source) { screen, step in
            if step == 1 { screen.move(CGPoint(x: 100, y: 20), held: false) }
            if step == 20 { screen.runtime.root.scrollOffset.y = 130 }
            if step == 25 { screen.painter.hoverColored = nil }
        }
        XCTAssertEqual(frames[24].last, "wake none")
        XCTAssertNotEqual(frames[25].last, "wake none")
    }
}
