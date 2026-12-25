@testable import LoomDesktop
import CLoomHost
import LoomCompiler
import LoomCore
import XCTest

final class SceneCarryTests: XCTestCase {
    private final class Window: LoomRenderWindow {
        let id: UInt32 = 0
        let screen: Screen?
        var shown: [Screen] { screen.map { [$0] } ?? [] }
        var stage: DesktopStage? { nil }

        init(_ screen: Screen) { self.screen = screen }

        func perform<T>(_ work: () throws -> T) rethrows -> T { try work() }
        func retitle(_ title: String) {}
        func dragFiles(_ paths: [String], from screen: Screen) -> Bool { false }
    }

    private struct Film {
        let frame: (Double) -> Void
        let step: (Int) -> Bool
    }

    private final class Stage {
        let screen: Screen
        let photo: UInt32
        var size: CGSize

        init(_ screen: Screen, _ photo: UInt32, _ size: CGSize) { (self.screen, self.photo, self.size) = (screen, photo, size) }

        func zoom(_ columns: Int, _ animation: Double = 0.3) { screen.change(animation) { $0.set("columns", .int(columns)) } }

        func show(_ side: UInt32) {
            let pixels: [UInt8] = (0..<side * side).flatMap { [UInt8(truncatingIfNeeded: $0 &* 37), UInt8(truncatingIfNeeded: $0 &* 91), 140, 255] }
            XCTAssertTrue(loom_image_show(photo, side, side, pixels, pixels.count))
        }
    }

    private struct Chance {
        var state: UInt64

        mutating func unit() -> Double {
            state = state &* 6_364_136_223_846_793_005 &+ 1_442_695_040_888_963_407
            return Double(state >> 11) / Double(1 << 53)
        }
    }

    private struct Shown {
        let picture: Data
        let painted: Int
        let replayed: Int
    }

    private static var film: Film?

    private let grid = """
    state columns = 3
    ScrollView {
        LazyGrid(columns: columns, spacing: 2) {
            for n in range(80) key n {
                ZStack(alignment: .bottomTrailing) {
                    ZStack {
                        Rect().fill("accent").fillWidth().fillHeight()
                        if n % 2 == 0 { Image("photo").contentMode("fill").fillWidth().fillHeight() }
                    }.clip()
                    if n % 3 == 0 {
                        HStack(spacing: 3) {
                            Circle().fill(.white).frame(width: 5, height: 5)
                            Text("0:\\(n)").font(size: 9).color(.white)
                        }.padding(h: 4, v: 2).background("#00000080").cornerRadius(6).margin(3)
                    }
                }.frame(width: "100%").aspect(1).cornerRadius(6)
            }
        }
    }.fillWidth().fillHeight().background(.background)
    """

    private func picture(_ size: CGSize, _ film: Film) throws -> Data {
        Self.film = film
        defer { Self.film = nil }
        let file = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString + ".png")
        defer { try? FileManager.default.removeItem(at: file) }
        XCTAssertTrue(loom_host_capture(file.path, Float(size.width), Float(size.height), 2, { _, _, scale, _ in SceneCarryTests.film?.frame(Double(scale)) },
                                        { _, _, _, _, _, _ in }, { _, _, _, _, _ in }, { _, _, _ in }, { SceneCarryTests.film?.step(Int($0)) ?? false }))
        return try Data(contentsOf: file)
    }

    private func play(_ source: String, _ steps: Int, carries: Bool, _ act: (Int, Stage) -> Void) throws -> Shown {
        let size = CGSize(width: 240, height: 320), photo = loom_image_create()
        defer { loom_image_close(photo) }
        let screen = try Screen(document: LoomCompiler.compile(source), title: "", size: size, state: [:]), stage = Stage(screen, photo, size)
        screen.images.host = { name, _ in name == "photo" ? HostPicture(id: photo) : nil }
        var time = 0.0, painted = 0
        screen.clock.uptime = { time }
        let outer = RenderWindows.current
        RenderWindows.current = Window(screen)
        defer { RenderWindows.current = outer }
        return try withoutActuallyEscaping(act) { act in
            let picture = try self.picture(size, Film(frame: { scale in
                painted += 1
                _ = screen.frame(stage.size, scale: scale, time: time)
            }, step: { step in
                guard step < steps else { return false }
                time = Double(step + 1) / 120
                act(step, stage)
                if !carries { RenderWindows.current.redraw() }
                loom_host_send_frame(time)
                return true
            }))
            return Shown(picture: picture, painted: painted, replayed: screen.painter.replayed)
        }
    }

    @discardableResult
    private func compare(_ steps: Int, of source: String? = nil, carried least: Int, _ name: String = "", _ act: (Int, Stage) -> Void) throws -> (carried: Shown, painted: Shown) {
        let painted = try play(source ?? grid, steps, carries: false, act), carried = try play(source ?? grid, steps, carries: true, act)
        XCTAssertEqual(carried.picture, painted.picture, "\(name) step \(steps)")
        XCTAssertGreaterThanOrEqual(painted.painted - carried.painted, least, "\(name) step \(steps)")
        return (carried, painted)
    }

    func testACarriedZoomLooksLikeAPaintedOne() throws {
        for (from, to) in [(3, 5), (5, 3), (4, 5), (4, 2)] {
            for steps in [4, 7, 12, 20, 29, 37, 42] {
                try compare(steps, carried: min(steps, 38) - 5, "\(from) to \(to)") { step, stage in
                    if step == 0 {
                        stage.show(8)
                        stage.zoom(from, 0)
                    }
                    if step == 2 { stage.zoom(to) }
                }
            }
        }
    }

    func testARadiusThatNothingShowsMovesWithAZoom() throws {
        let rounded = grid.replacingOccurrences(of: ".aspect(1).cornerRadius(6)", with: ".aspect(1).cornerRadius(columns < 5 ? 8 : 2)")
        XCTAssertNotEqual(rounded, grid)
        for (source, moves) in [(rounded, true), (rounded.replacingOccurrences(of: "columns < 5 ? 8 : 2)", with: "columns < 5 ? 8 : 2).background(\"surface\")"), false)] {
            for steps in [4, 12, 29, 42] {
                try compare(steps, of: source, carried: moves ? min(steps, 19) - 5 : 0, "moves \(moves)") { step, stage in
                    if step == 0 { stage.show(8) }
                    if step == 2 { stage.zoom(5) }
                    if step == 20 { stage.zoom(6) }
                }
            }
        }
    }

    func testATileThatLeftDuringAZoomComesBackFromItsPlace() throws {
        let bare = grid.replacingOccurrences(of: "if n % 3 == 0", with: "if n < 0")
        XCTAssertNotEqual(bare, grid)
        for steps in [36, 38, 44] {
            try compare(steps, of: bare, carried: 28) { step, stage in
                if step == 0 {
                    stage.show(8)
                    stage.zoom(3, 0)
                }
                if step == 1 { stage.screen.scroll(CGPoint(x: 100, y: 100), dx: 0, dy: -427.4, precise: true) }
                if step == 4 { stage.zoom(6) }
                if step == 34 { stage.zoom(7) }
            }
        }
    }

    func testAZoomInterruptedAtAnyMomentLooksLikeAPaintedOne() throws {
        var carried = 0
        for seed in 1...12 {
            var chance = Chance(state: UInt64(seed)), acts: [Int: (Stage) -> Void] = [0: { $0.show(8) }], at = 2
            while at < 70 {
                let columns = 2 + Int(chance.unit() * 5), dy = chance.unit() * 160 - 100, choice = chance.unit()
                acts[at] = { stage in
                    if choice < 0.75 { stage.zoom(columns) } else { stage.screen.scroll(CGPoint(x: 100, y: 100), dx: 0, dy: dy, precise: true) }
                }
                at += 1 + Int(chance.unit() * 24)
            }
            let shown = try compare(30 + Int(chance.unit() * 45), carried: 0, "seed \(seed)") { acts[$0]?($1) }
            carried += shown.painted.painted - shown.carried.painted
        }
        XCTAssertGreaterThanOrEqual(carried, 60)
    }

    func testAPhotoThatArrivesDuringAZoomIsShown() throws {
        for steps in [10, 13, 30, 42] {
            let shown = try compare(steps, carried: 0) { step, stage in
                if step == 2 { stage.zoom(5) }
                if step == 9 { stage.show(8) }
            }
            let missing = try play(grid, steps, carries: true) { step, stage in if step == 2 { stage.zoom(5) } }
            XCTAssertNotEqual(shown.carried.picture, missing.picture, "step \(steps)")
        }
    }

    func testAThemeOrASizeThatChangesDuringAZoomIsShown() throws {
        for steps in [10, 13, 30, 42] {
            let changes: [(String, Int, (Stage) -> Void)] = [("theme", steps / 3, { $0.screen.repaint(dark: true) }), ("size", 3, { $0.size.width = 200 })]
            for (name, least, change) in changes {
                let shown = try compare(steps, carried: least, name) { step, stage in
                    if step == 0 { stage.show(8) }
                    if step == 2 { stage.zoom(5) }
                    if step == 9 {
                        change(stage)
                        RenderWindows.current.redraw()
                    }
                }
                let kept = try play(grid, steps, carries: true) { step, stage in
                    if step == 0 { stage.show(8) }
                    if step == 2 { stage.zoom(5) }
                }
                XCTAssertNotEqual(shown.carried.picture, kept.picture, "\(name) step \(steps)")
            }
        }
    }

    private func list(_ row: String, _ corners: String = "") -> String {
        """
        state columns = -1
        ScrollView {
            VStack(spacing: 4) {
                for n in range(40) key n {
                    HStack(spacing: 6) {
                        \(row)
                        ZStack { Rect().fill("red").frame(width: 60, height: 20) }.frame(width: 40, height: 14)\(corners).clip()
                    }
                    .padding(4).fillWidth().background("surface")
                }
            }
        }
        .fillWidth().fillHeight()
        """
    }

    func testRowsAreReplayedBesideAFlight() throws {
        let flying = "Rect().fill(\"accent\").frame(width: columns == n ? 90 : 20, height: 20)"
        for (row, corners, least) in [(flying, "", 25), (flying, ".cornerRadius(5)", 0), (flying + ".opacity(columns == n ? 0.4 : 1)", ".cornerRadius(5)", 0)] {
            for steps in [11, 12, 20, 30, 46] {
                let shown = try compare(steps, of: list(row, corners), carried: steps > 40 ? least : 0) { step, stage in
                    if step == 3 { stage.zoom(3, 0) }
                    if step == 10 { stage.zoom(5) }
                }
                if steps == 11 { XCTAssertEqual(shown.carried.replayed, shown.painted.replayed) }
                XCTAssertGreaterThan(shown.carried.replayed, 0)
            }
        }
    }
}
