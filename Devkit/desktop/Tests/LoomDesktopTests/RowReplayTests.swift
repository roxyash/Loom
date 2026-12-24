@testable import LoomDesktop
import CLoomHost
import LoomCompiler
import LoomCore
import XCTest

final class RowReplayTests: XCTestCase {
    private struct Film {
        let size: CGSize
        let scale: Float
        let frame: (Double) -> Void
        let step: (Int) -> Bool
    }

    private static var film: Film?

    private func picture(_ film: Film) throws -> Data {
        Self.film = film
        defer { Self.film = nil }
        let file = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString + ".png")
        defer { try? FileManager.default.removeItem(at: file) }
        XCTAssertTrue(loom_host_capture(file.path, Float(film.size.width), Float(film.size.height), film.scale, { _, _, scale, _ in RowReplayTests.film?.frame(Double(scale)) },
                                        { _, _, _, _, _, _ in }, { _, _, _, _, _ in }, { _, _, _ in }, { RowReplayTests.film?.step(Int($0)) ?? false }))
        return try Data(contentsOf: file)
    }

    private let source = """
    state rows = []
    state ink = "text"
    ScrollView {
        VStack(spacing: 6) {
            for row in rows key row.id {
                HStack(spacing: 8) {
                    Circle().fill("accent").frame(width: 28, height: 28)
                    VStack(alignment: "leading", spacing: 3) {
                        Text(row.title).font(size: 13, weight: "bold")
                        Text(row.body).font(size: 12).color("secondary")
                        Text("plain")
                        if row.id % 4 == 2 { HStack(spacing: 4) { for n in [1, 2] key n { HStack { Rect().fill("accent").frame(width: 6 + n, height: 8) } } }.replicate(count: 3, x: 30, opacity: -0.2) }
                        if row.id % 4 == 3 { Text("round the edge").font(size: 10).frame(width: 90, height: 40).alongPath(radius: 12, speed: 20) }
                        if row.live > 0 { Text("live").font(size: 11).keyframes(opacity: [1, 0.2, 1], duration: 0.4, repeat: true, restart: row.live) }
                        ZStack { Rect().fill("red").frame(width: 60, height: 20) Text("cut off here") }.frame(width: 40, height: 14).cornerRadius(5).clip()
                    }
                    .padding(8).background("surface").cornerRadius(10).border("separator", width: 1)
                }
                .padding(4).hoverColor("highlight").animation(0.2)
            }
        }
    }
    .color(ink).fillWidth().fillHeight().id("feed")
    """

    private func rows(_ count: Int, edited: Int? = nil) -> Value {
        .list((0..<count).map { i in
            .record(["id": .int(i), "title": .string("Row \(i)"), "body": .string(i == edited ? "edited" : String(repeating: "word \(i) ", count: 1 + i % 5)), "live": .int(i % 4 == 1 ? (i == 25 && edited != nil ? 2 : 1) : 0)])
        })
    }

    private func feed(steps: Int, scale: Float, reuses: Bool) throws -> (picture: Data, replayed: Int) {
        let size = CGSize(width: 260, height: 300)
        let screen = try Screen(document: LoomCompiler.compile(source), title: "", size: size, state: ["rows": rows(30)])
        var time = 0.0
        screen.painter.reusesRows = reuses
        screen.clock.uptime = { time }
        let picture = try picture(Film(size: size, scale: scale, frame: { screen.frame(size, scale: $0, time: time) }, step: { step in
            guard step < steps else { return false }
            time = Double(step + 1) / 60
            screen.scroll(CGPoint(x: 100, y: 100), dx: 0, dy: step % 9 == 8 ? 11.3 : step % 5 == 4 ? -3.7 : -6, precise: true)
            switch step {
            case 8: screen.change(0) { $0.set("rows", self.rows(30, edited: 2)) }
            case 14: screen.move(CGPoint(x: 120, y: 90), held: false)
            case 20: screen.change(0) { $0.set("ink", "accent") }
            case 26: screen.repaint(dark: true)
            case 32: screen.change(0.2) { $0.set("rows", self.rows(31, edited: 3)) }
            default: break
            }
            return true
        }))
        return (picture, screen.painter.replayed)
    }

    func testReplayedRowsLookLikePaintedOnes() throws {
        for scale in [Float(1), 2] {
            for steps in [3, 7, 9, 13, 15, 18, 21, 25, 27, 31, 33, 37, 48] {
                let painted = try feed(steps: steps, scale: scale, reuses: false), replayed = try feed(steps: steps, scale: scale, reuses: true)
                XCTAssertEqual(painted.replayed, 0)
                XCTAssertGreaterThan(replayed.replayed, 0)
                XCTAssertEqual(replayed.picture, painted.picture, "step \(steps) at \(scale)x")
            }
        }
    }

    private struct Run {
        let picture: Data
        let passed: Int
        let traces: [String]
    }

    private func play(_ source: String, steps: Int, scale: Float = 1, reuses: Bool, _ script: @escaping (Screen, Int) -> Void) throws -> Run {
        let size = CGSize(width: 200, height: 160)
        let screen = try Screen(document: LoomCompiler.compile(source), title: "", size: size, state: [:])
        var time = 0.0, traces: [String] = []
        screen.painter.reusesRows = reuses
        screen.clock.uptime = { time }
        let picture = try picture(Film(size: size, scale: scale, frame: { screen.frame(size, scale: $0, time: time) }, step: { step in
            traces.append(self.trace(screen))
            guard step < steps else { return false }
            time = Double(step + 1) / 60
            script(screen, step)
            return true
        }))
        return Run(picture: picture, passed: screen.painter.passed, traces: traces)
    }

    private func trace(_ screen: Screen) -> String {
        var places: [String] = [], index = 0
        screen.runtime.root.forEachDescendant { e in
            let place = screen.painter.animations.place(of: e)
            if place != e.frame { places.append("\(index) \(place)") }
            index += 1
        }
        return "\(screen.painter.wake.map { "\($0)" } ?? "rests") \(places)"
    }

    private func compare(_ source: String, steps: [Int], passes: Bool = true, file: StaticString = #filePath, line: UInt = #line, _ script: @escaping (Screen, Int) -> Void) throws {
        var passed = 0
        for scale in [Float(1), 2] {
            for steps in steps {
                let whole = try play(source, steps: steps, scale: scale, reuses: false, script), short = try play(source, steps: steps, scale: scale, reuses: true, script)
                XCTAssertEqual(whole.passed, 0, file: file, line: line)
                XCTAssertEqual(short.picture, whole.picture, "step \(steps) at \(scale)x", file: file, line: line)
                XCTAssertEqual(short.traces, whole.traces, "step \(steps) at \(scale)x", file: file, line: line)
                passed += short.passed
            }
        }
        XCTAssertEqual(passed > 0, passes, file: file, line: line)
    }

    private func grid(_ tile: String, _ look: String = "") -> String {
        """
        state items = range(60)
        state columns = 4
        state big = false
        state far = []
        ScrollView {
            LazyGrid(columns: columns, spacing: 2) {
                for it in items key it {
                    ZStack(alignment: .bottomTrailing) {
                        ZStack { Rect().fill(it % 2 == 0 ? "accent" : "red").fillWidth().fillHeight(); Text("\\(it)").font(size: 11) }.fillWidth().fillHeight().clip()
                        \(tile)
                    }.frame(width: "100%").aspect(1).cornerRadius(columns < 5 ? 8 : 2)\(look).animation(.snappy)
                }
            }
        }.fillWidth().fillHeight().background("background").id("grid")
        """
    }

    private func column(_ screen: Screen, _ count: Int, _ animation: Double = 0.3) { screen.change(animation) { $0.set("columns", .int(count)) } }

    func testTilesComeInAndGoOutWhileTheyMove() throws {
        try compare(grid("if it % 3 == 0 { HStack { Rect().fill(\"text\").frame(width: 5, height: 5) }.padding(2).background(\"surface\").margin(2) }"), steps: [3, 6, 9, 12, 14, 17, 21, 26, 34, 48, 70]) { screen, step in
            switch step {
            case 1: self.column(screen, 7)
            case 7: self.column(screen, 3)
            case 12: self.column(screen, 6)
            case 18: self.column(screen, 2)
            case 24: self.column(screen, 5, 0)
            default: if step > 28, step < 40 { screen.scroll(CGPoint(x: 100, y: 80), dx: 0, dy: step < 34 ? -31.7 : 12, precise: true) }
            }
        }
    }

    func testTileThatLeavesAndReturnsIsWhereItWouldBe() throws {
        try compare(grid(""), steps: [8, 11, 13, 16, 20, 30]) { screen, step in
            if step == 1 { self.column(screen, 2, 0.6) }
            if step == 9 { self.column(screen, 7, 0.4) }
        }
    }

    func testChildAndShadowReachInFromAMovingRowOutside() throws {
        let rows = """
        state open = false
        VStack(spacing: 0) {
            Rect().fill("surface").frame(width: 60, height: open ? 170 : 150).animation(.snappy)
            for row in range(4) key row {
                ZStack(alignment: .bottomLeading) {
                    Rect().fill("red").frame(width: 20, height: row == 1 ? 120 : 10)
                    Rect().fill("accent").frame(width: 90, height: 30)
                }.frame(width: 90, height: 30).shadow(color: "text", radius: row == 0 ? 30 : 4, y: row == 0 ? -20 : 0, opacity: 0.8).animation(.snappy)
            }
        }.fillWidth()
        """
        try compare(rows, steps: [3, 5, 8, 12, 20, 40]) { screen, step in
            if step == 1 { screen.change(0.4) { $0.set("open", .bool(true)) } }
            if step == 9 { screen.change(0.3) { $0.set("open", .bool(false)) } }
        }
    }

    func testTurnBlurAndShadowThatStillFadeKeepTheirReach() throws {
        for change in ["scale(big ? 9 : 1)", "rotation(big ? 80 : 0)", "offset(y: big ? -90 : 0)", "blur(big ? 40 : 0)", "shadow(color: \"text\", radius: big ? 90 : 2, opacity: 0.9)"] {
            let rows = """
            state big = true
            state tall = 190
            VStack(spacing: 0) {
                Rect().fill("surface").frame(width: 60, height: tall).animation(.snappy)
                for row in range(3) key row {
                    HStack { Rect().fill("accent").frame(width: 90, height: 16) }.frame(width: 160, height: 16).\(change).animation(.bouncy)
                }
            }.fillWidth()
            """
            try compare(rows, steps: [3, 6, 11, 40]) { screen, step in
                if step == 1 { screen.change(0.5) { $0.set("big", .bool(false)); $0.set("tall", .int(200)) } }
            }
        }
    }

    func testChangeThatReachesAnOutsideTileInTheSameFrame() throws {
        try compare(grid("if contains(far, it) { Rect().fill(\"text\").frame(width: 9, height: 9) }"), steps: [4, 6, 9, 13, 24, 40]) { screen, step in
            if step == 1 { self.column(screen, 3, 0.5) }
            if step == 4 { screen.change(0) { $0.set("far", .list((20..<50).map { .int($0) })) } }
            if step == 5 { screen.change(0.4) { $0.set("far", .list((10..<30).map { .int($0) })) } }
            if step == 8 { screen.change(0) { $0.set("items", .list((3..<50).map { .int($0) })) } }
            if step == 10 { self.column(screen, 6, 0.2) }
        }
    }

    func testOutsideTilesComeToRestLikeVisibleOnes() throws {
        for reuses in [false, true] {
            var wakes: [Bool] = [], motions = 0
            let run = try play(grid(""), steps: 90, reuses: reuses) { screen, step in
                if step == 1 { self.column(screen, 3, 0.3) }
                wakes.append(screen.painter.wake == nil)
                if step == 89 { motions = screen.painter.animations.lending ? 1 : 0 }
            }
            XCTAssertEqual(run.passed > 0, reuses)
            XCTAssertEqual(wakes.last, true)
            XCTAssertEqual(motions, 0)
        }
    }

    func testMovingTilesAreFoundUnderThePointerInTheSamePlace() throws {
        let points = (0..<40).map { CGPoint(x: Double($0 * 37 % 200), y: Double($0 * 53 % 160)) }
        var found: [[String]] = []
        for reuses in [false, true] {
            var hits: [String] = []
            _ = try play(grid(""), steps: 30, reuses: reuses) { screen, step in
                if step == 1 { self.column(screen, 7) }
                if step == 9 { self.column(screen, 3) }
                hits += points.map { p in screen.hit(p) { $0.kind == .rect }.map { "\($0.element.frame) \($0.local)" } ?? "none" }
            }
            found.append(hits)
        }
        XCTAssertEqual(found[0], found[1])
        XCTAssertGreaterThan(Set(found[0]).count, 20)
    }

    func testPlayingViewsInAnOutsideTileKeepTheirTime() throws {
        let tile = "if it % 5 == 0 { Rect().fill(\"text\").frame(width: 12, height: 12).keyframes(opacity: [1, 0.1, 1], y: [0, -9, 0], duration: 0.37, repeat: true) }; if it % 5 == 1 { Spinner().frame(width: 12, height: 12) }"
        try compare(grid(tile), steps: [5, 9, 14, 20, 31, 45]) { screen, step in
            if step == 1 { self.column(screen, 2, 0.5) }
            if step == 11 { self.column(screen, 6, 0.4) }
            if step > 20, step < 28 { screen.scroll(CGPoint(x: 100, y: 80), dx: 0, dy: -23, precise: true) }
        }
    }

    private struct Random {
        var state: UInt64

        mutating func next(_ limit: Int) -> Int {
            state = state &* 6364136223846793005 &+ 1442695040888963407
            return Int((state >> 33) % UInt64(limit))
        }

        mutating func pick<T>(_ list: [T]) -> T { list[next(list.count)] }
        mutating func flag() -> String { "b\(next(4))" }

        mutating func looks(_ count: Int) -> String {
            (0..<next(count + 1)).map { _ in
                switch next(17) {
                case 0: return ".scale(\(flag()) ? \(pick([0.3, 1.5, 4])) : 1)"
                case 1: return ".rotation(\(flag()) ? \(pick([20, 90])) : 0)"
                case 2: return ".offset(x: 0, y: \(flag()) ? \(pick([-70, -20, 60])) : 0)"
                case 3: return ".opacity(\(flag()) ? 0.4 : 1)"
                case 4: return ".blur(\(flag()) ? 6 : 0)"
                case 5: return ".shadow(color: \"text\", radius: \(flag()) ? \(pick([5, 30, 70])) : \(pick([0, 9])), y: \(pick([-20, 0, 8])), opacity: 0.7)"
                case 6, 7: return ".cornerRadius(\(flag()) ? 9 : 2)"
                case 8: return ".clip()"
                case 9, 10: return ".background(\(flag()) ? \"accent\" : \"surface\")"
                case 11: return ".border(\"red\", \(flag()) ? 3 : 0)"
                case 12: return ".padding(\(flag()) ? 6 : 1)"
                case 13: return ".backdrop(blur: 4)"
                case 14: return ".zIndex(\(flag()) ? 1 : 0)"
                case 15: return ".hidden(\(flag()))"
                default: return ".animation(\(pick([".snappy", ".bouncy", "0.2", ".linear(0.3)"])))"
                }
            }.joined()
        }

        mutating func part(_ depth: Int) -> String {
            if depth == 0 || next(3) == 0 {
                return next(3) == 0 ? "Text(\"\\(it) of\").font(size: \(pick([9, 14, 30])))" + looks(1) : "Rect().fill(\"\(pick(["red", "accent", "text"]))\").frame(width: \(pick([6, 20, 60])), height: \(flag()) ? \(pick([5, 18])) : \(pick([8, 40, 150])))" + looks(2)
            }
            let inside = (0...next(2)).map { _ in part(depth - 1) }.joined(separator: "\n")
            return "\(pick(["HStack(spacing: 2)", "VStack(spacing: 1)", "ZStack(alignment: .bottomLeading)", "ZStack"])) {\n\(inside)\n}" + looks(2)
        }

        mutating func rows() -> String {
            let height = "\(flag()) ? \(pick([14, 30])) : \(pick([20, 55]))"
            return """
            for it in items key it {
                ZStack(alignment: .\(pick(["bottomTrailing", "topLeading", "bottom"]))) {
                    \(part(2))
                }.frame(height: \(height))\(pick([".fillWidth()", "", ".frame(width: 40)"]))\(looks(2))\(pick([".animation(.snappy)", ".animation(.bouncy)", "", ".animation(0.25)"]))
            }
            """
        }

        mutating func document() -> String {
            let rows = rows()
            let body = pick(["VStack(spacing: 2) {\n\(rows)\n}", "VStack(spacing: 0) {\nRect().fill(\"surface\").frame(width: 50, height: n * 12).animation(.snappy)\n\(rows)\n}",
                             "ScrollView { LazyGrid(columns: columns, spacing: 2) {\n\(rows)\n} }.fillWidth().fillHeight()", "ScrollView { VStack(spacing: 3) {\n\(rows)\n} }.fillWidth().fillHeight()",
                             "ScrollView { List(spacing: 1) {\n\(rows)\n} }.fillWidth().fillHeight()"])
            let states = (0..<4).map { "state b\($0) = \(next(2) == 0)" } + ["state n = \(next(16))", "state columns = \(2 + next(5))", "state items = range(\(pick([6, 24, 60])))"]
            return states.joined(separator: "\n") + "\nZStack(alignment: .topLeading) {\n\(body)\n}.fillWidth().fillHeight()\(pick(["", "", "", ".opacity(0.6)", ".rotation(8)", ".scale(0.8)"]))"
        }
    }

    func testRandomMovingLayoutsLookAsIfEveryRowWerePainted() throws {
        let first = ProcessInfo.processInfo.environment["GLIDE_FIRST"].flatMap(UInt64.init) ?? 1
        let seeds = ProcessInfo.processInfo.environment["GLIDE_SEEDS"].flatMap(UInt64.init) ?? 40
        var passed = 0
        for seed in first..<first + seeds {
            var random = Random(state: seed &* 0x9E37_79B9_7F4A_7C15)
            let source = random.document(), steps = 5 + random.next(45), scale = random.pick([Float(1), 1.5, 2]), script = random
            func run(_ reuses: Bool) throws -> Run {
                var random = script
                return try play(source, steps: steps, scale: scale, reuses: reuses) { screen, step in
                    guard random.next(5) == 0 || step == 1 else { return }
                    let animation = random.pick([0, 0.15, 0.3, 0.6])
                    for _ in 0...random.next(2) {
                        switch random.next(8) {
                        case 0, 1: let count = 2 + random.next(7); screen.change(animation) { $0.set("columns", .int(count)) }
                        case 2, 3: let name = "b\(random.next(4))", on = random.next(2) == 0; screen.change(animation) { $0.set(name, .bool(on)) }
                        case 4: let count = random.next(16); screen.change(animation) { $0.set("n", .int(count)) }
                        case 5: let start = random.next(8), count = random.pick([5, 24, 60]); screen.change(animation) { $0.set("items", .list((start..<start + count).map { .int($0) })) }
                        case 6: screen.move(CGPoint(x: random.next(200), y: random.next(160)), held: false)
                        default: screen.scroll(CGPoint(x: 100, y: 80), dx: 0, dy: Double(random.next(160)) - 100, precise: true)
                        }
                    }
                }
            }
            let whole = try run(false), short = try run(true)
            XCTAssertEqual(short.picture, whole.picture, "seed \(seed)\n\(source)")
            XCTAssertEqual(short.traces, whole.traces, "seed \(seed)\n\(source)")
            if testRun?.failureCount != 0 { return }
            passed += short.passed
        }
        XCTAssertGreaterThan(passed, Int(seeds))
    }
}
