@testable import LoomDesktop
import CLoomHost
import LoomCompiler
import LoomCore
#if LOOM_PORTABLE
import LoomNavigation
@testable import LoomUI
#endif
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
        let root: Screen
        let screens: [Screen]
        let photo: UInt32
        var size: CGSize
        var screen: Screen { screens[0] }
        #if LOOM_PORTABLE
        var views: [LoomView] = []
        var desk: DesktopStage?
        #endif

        init(_ root: Screen, showing screens: [Screen], _ photo: UInt32, _ size: CGSize) { (self.root, self.screens, self.photo, self.size) = (root, screens, photo, size) }

        func zoom(_ columns: Int, _ animation: Double = 0.3, in screen: Int = 0) { screens[screen].change(animation) { $0.set("columns", .int(columns)) } }

        func show(_ side: UInt32) {
            let pixels: [UInt8] = (0..<side * side).flatMap { [UInt8(truncatingIfNeeded: $0 &* 37), UInt8(truncatingIfNeeded: $0 &* 91), 140, 255] }
            XCTAssertTrue(loom_image_show(photo, side, side, pixels, pixels.count))
            RenderWindows.current.redraw()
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

    private typealias Opening = (CGSize, UInt32) throws -> Stage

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

    private func alone(_ source: String) -> Opening {
        { size, photo in
            let screen = try Screen(document: LoomCompiler.compile(source), title: "", size: size, state: [:])
            return Stage(screen, showing: [screen], photo, size)
        }
    }

    private func play(_ open: Opening, _ steps: Int, carries: Bool, _ act: (Int, Stage) -> Void) throws -> Shown {
        let size = CGSize(width: 240, height: 320), photo = loom_image_create()
        defer { loom_image_close(photo) }
        let stage = try open(size, photo), screen = stage.root
        var time = 0.0, painted = 0
        for shown in stage.screens {
            let host = shown.images.host
            shown.images.host = { name, size in name == "photo" ? HostPicture(id: photo) : name == "film" ? HostPicture(id: photo, next: 1.0 / 30) : host?(name, size) }
            shown.clock.uptime = { time }
        }
        screen.clock.uptime = { time }
        #if LOOM_PORTABLE
        LoomHostMotion.now = { time }
        #endif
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
            return Shown(picture: picture, painted: painted, replayed: stage.screen.painter.replayed)
        }
    }

    @discardableResult
    private func compare(_ steps: Int, of source: String? = nil, in open: Opening? = nil, carried least: Int, _ name: String = "", _ act: (Int, Stage) -> Void) throws -> (carried: Shown, painted: Shown) {
        let open = open ?? alone(source ?? grid), painted = try play(open, steps, carries: false, act), carried = try play(open, steps, carries: true, act)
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

    func testTheClockMovesOnInACarriedFrame() throws {
        try compare(30, carried: 24) { step, stage in
            if step == 2 { stage.zoom(5) }
            if step > 2 { XCTAssertEqual(stage.screen.clock.advanced, Double(step) / 120, accuracy: 1e-9) }
        }
    }

    func testATileWhoseCornersChangeWithoutPaintingThemIsCarried() throws {
        let tile = ".aspect(1).cornerRadius(6)"
        XCTAssertTrue(grid.contains(tile))
        let source = grid.replacingOccurrences(of: tile, with: ".aspect(1).cornerRadius(columns < 4 ? 6 : 2).animation(.snappy)")
        for (from, to) in [(3, 5), (5, 3)] {
            for steps in [4, 7, 12, 20] {
                try compare(steps, of: source, carried: steps - 5, "\(from) to \(to)") { step, stage in
                    if step == 0 {
                        stage.show(8)
                        stage.zoom(from, 0)
                    }
                    if step == 2 { stage.zoom(to) }
                }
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

    func testAWheelDuringAZoomMovesTheKeptScene() throws {
        for (steps, dy) in [(12, -6.0), (14, -30), (22, -6), (30, -30), (42, -14)] {
            for change in [false, true] {
                try compare(steps, carried: min(steps, 38) - (change ? 12 : 9), "wheel \(dy), change \(change)") { step, stage in
                    if step == 0 { stage.show(8) }
                    if step == 2 { stage.zoom(5) }
                    if step >= 7, step < 14 { stage.screen.scroll(CGPoint(x: 100, y: 100), dx: 0, dy: dy, precise: true) }
                    if change, step == 14 { stage.zoom(4) }
                }
            }
        }
    }

    func testABarThatFadesDuringAZoomLooksLikeAPaintedOne() throws {
        for steps in [116, 122, 126, 140, 150, 156, 165] {
            try compare(steps, carried: min(steps, 151) - 9) { step, stage in
                if step == 0 { stage.show(8) }
                if step == 3 { stage.screen.scroll(CGPoint(x: 100, y: 100), dx: 0, dy: -30, precise: true) }
                if step == 113 { stage.zoom(5) }
            }
        }
    }

    func testAWheelDuringAFlightBesideStandingRowsLooksLikeAPaintedOne() throws {
        for steps in [12, 14, 20, 30, 46] {
            try compare(steps, of: list("Rect().fill(\"accent\").frame(width: columns == n ? 90 : 20, height: 20)"), carried: 0) { step, stage in
                if step == 3 { stage.zoom(3, 0) }
                if step == 8 { stage.zoom(5) }
                if step >= 11, step < 17 { stage.screen.scroll(CGPoint(x: 100, y: 100), dx: 0, dy: -20, precise: true) }
            }
        }
    }

    func testAPhotoThatArrivesDuringAZoomIsShown() throws {
        for steps in [10, 13, 30, 42] {
            let shown = try compare(steps, carried: min(steps, 38) - 5) { step, stage in
                if step == 2 { stage.zoom(5) }
                if step == 9 { stage.show(8) }
            }
            let missing = try play(alone(grid), steps, carries: true) { step, stage in if step == 2 { stage.zoom(5) } }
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
                let kept = try play(alone(grid), steps, carries: true) { step, stage in
                    if step == 0 { stage.show(8) }
                    if step == 2 { stage.zoom(5) }
                }
                XCTAssertNotEqual(shown.carried.picture, kept.picture, "\(name) step \(steps)")
            }
        }
    }

    private func tiles(_ tile: String, above: String = "") -> String {
        """
        state columns = 3
        state shown = true
        state picked = -1
        state name = "Loom"
        VStack(spacing: 4) {
            \(above)
            ScrollView {
                LazyGrid(columns: columns, spacing: 2) {
                    for n in range(60) key n {
                        ZStack {
                            ZStack {
                                Rect().fill(picked == n ? "red" : "accent").fillWidth().fillHeight()
                                \(tile)
                            }.clip()
                        }.frame(width: "100%").aspect(1).cornerRadius(6).onTap { picked = n }
                    }
                }
            }.fillWidth().fillHeight()
        }.fillWidth().fillHeight().background(.background)
        """
    }

    private func disturb(_ source: String, _ name: String, carried least: Int = 10, _ act: @escaping (Int, Stage) -> Void) throws {
        var carried = 0
        for steps in [11, 12, 16, 24, 36, 44] {
            let shown = try compare(steps, of: source, carried: 0, name) { step, stage in
                if step == 0 { stage.show(8) }
                if step == 2 { stage.zoom(5) }
                act(step, stage)
            }
            carried += shown.painted.painted - shown.carried.painted
        }
        XCTAssertGreaterThanOrEqual(carried, least, name)
    }

    func testATapDuringAZoomIsShown() throws {
        for (x, y) in [(120.0, 40.0), (200.0, 150.0), (40.0, 250.0)] {
            try disturb(tiles(""), "tap") { step, stage in
                let point = CGPoint(x: x, y: y)
                if step == 8 { stage.screen.down(point, button: 0, clicks: 1, modifiers: 0) }
                if step == 11 { stage.screen.up(point, button: 0, clicks: 1, modifiers: 0) }
            }
        }
    }

    func testAZoomIsKeptAgainAfterATap() throws {
        for steps in [13, 14, 20, 60, 90] {
            try compare(steps, of: tiles(""), carried: min(steps, 72) - 12) { step, stage in
                let point = CGPoint(x: 120, y: 40)
                if step == 2 { stage.zoom(5, 0.6) }
                if step == 5 { stage.screen.down(point, button: 0, clicks: 1, modifiers: 0) }
                if step == 9 { stage.screen.up(point, button: 0, clicks: 1, modifiers: 0) }
            }
        }
    }

    func testAPointerThatHoversOverMovingTilesIsShown() throws {
        let tile = "Rect().fill(\"surface\").hoverColor(\"#0000ff\").fillWidth().fillHeight().margin(6)"
        try disturb(tiles(tile), "hover") { step, stage in
            if step >= 5, step % 5 == 0 { stage.screen.move(CGPoint(x: 20 + step * 5, y: 60 + step * 3), held: false) }
        }
        try disturb(tiles(tile), "still pointer") { step, stage in
            if step == 1 { stage.screen.move(CGPoint(x: 100, y: 100), held: false) }
        }
    }

    func testTilesThatLeaveAndComeBackDuringAZoomAreShown() throws {
        try disturb(tiles("if shown || n % 3 > 0 { Circle().fill(.white).frame(width: 9, height: 9) }"), "content") { step, stage in
            if step == 7 { stage.screen.change(0) { $0.set("shown", .bool(false)) } }
            if step == 14 { stage.screen.change(0) { $0.set("shown", .bool(true)) } }
        }
        try disturb(tiles(""), "columns") { step, stage in
            if step == 9 { stage.zoom(2) }
            if step == 15 { stage.zoom(5) }
            if step == 21 { stage.zoom(3) }
        }
    }

    func testACaretBlinksBesideAZoom() throws {
        for lead in [0, 40] {
            for steps in [11, 30, 62, 80, 100, 124] {
                try compare(steps, of: tiles("", above: "TextField(\"Name\", text: $name).id(\"name\").fillWidth()"), carried: steps - 16, "caret") { step, stage in
                    if step == 0 { XCTAssertTrue(stage.screen.focus(on: "name")) }
                    if step == 2 + lead { stage.zoom(5, 0.6) }
                }
            }
        }
    }

    func testAVideoInATileKeepsPlayingDuringAZoom() throws {
        try disturb(tiles("if n % 2 == 0 { Image(\"film\").contentMode(\"fill\").fillWidth().fillHeight() }"), "video") { step, stage in
            if step % 4 == 0 { stage.show(UInt32(4 + step / 4)) }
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

    func testAFrameThatIsAskedForDuringAFlightDoesNotEndIt() throws {
        let row = "Image(\"photo\").contentMode(\"fill\").frame(width: columns == n ? 90 : 20, height: 20)"
        for steps in [22, 26, 40] {
            try compare(steps, of: list(row), carried: min(steps, 44) - 18) { step, stage in
                if step == 0 { stage.show(8) }
                if step == 3 { stage.zoom(3, 0) }
                if step == 10 { stage.zoom(5) }
                if step == 16 || step == 20 { RenderWindows.current.redraw() }
            }
        }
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

    #if LOOM_PORTABLE
    override func tearDown() {
        (LoomView.makeSurface, LoomHostMotion.onNeedsFrame) = (nil, nil)
        LoomHostMotion.now = { LoomHostClock.now }
        super.tearDown()
    }

    private final class Photos: LoomImageSource {
        private var waiting: [(name: String, update: (LoomPixelImage?, Bool) -> Void)] = []

        func handles(_ name: String) -> Bool { name.hasPrefix("peer:") }

        func loadImage(_ name: String, size: CGSize, scale: CGFloat, update: @escaping (LoomPixelImage?, Bool) -> Void) -> LoomImageRequest? {
            waiting.append((name, update))
            return LoomImageRequest {}
        }

        func deliver(_ isWanted: (Int) -> Bool = { _ in true }) {
            let ready = waiting.filter { Int($0.name.dropFirst(5)).map(isWanted) == true }
            waiting.removeAll { Int($0.name.dropFirst(5)).map(isWanted) == true }
            for photo in ready {
                let shade = UInt8(truncatingIfNeeded: photo.name.utf8.reduce(0) { $0 &* 31 &+ Int($1) })
                photo.update(LoomPixelImage.made(width: 2, height: 2, bytesPerRow: 8, pixels: [shade, 40, 90, 255, 200, shade, 10, 255, 20, 220, shade, 255, shade, shade, 140, 255]), false)
            }
        }
    }

    private func views(_ sources: [String], _ photos: Photos? = nil) -> Opening {
        { size, photo in
            prepareDesktopText()
            DesktopStage.install()
            LoomHostMotion.now = { 0 }
            let window = LoomViewWindow(size: size), height = size.height / CGFloat(sources.count)
            let views = try sources.enumerated().map { index, source in
                let place = CGRect(x: 0, y: CGFloat(index) * height, width: size.width, height: height)
                let view = LoomView(document: try LoomCompiler.compile(source), context: LoomUIContext(theme: .light, localize: { $0 }), frame: place, images: photos, trust: .app)
                window.root.addSubview(view)
                return view
            }
            let desk = try DesktopStage(window, title: ""), root = desk.embed()
            desk.arrange(in: size, scale: 2, time: 0)
            let stage = Stage(root, showing: try views.map { try XCTUnwrap($0.surface as? Screen) }, photo, size)
            (stage.views, stage.desk) = (views, desk)
            return stage
        }
    }

    func testAZoomInAViewLooksLikeAPaintedOne() throws {
        for (from, to) in [(3, 5), (5, 3), (4, 2)] {
            for steps in [4, 7, 12, 20, 29, 37, 42] {
                try compare(steps, in: views([grid]), carried: min(steps, 38) - 5, "\(from) to \(to)") { step, stage in
                    if step == 0 {
                        stage.show(8)
                        stage.zoom(from, 0)
                    }
                    if step == 2 { stage.zoom(to) }
                }
            }
        }
    }

    func testAZoomBesideOtherViewsLooksLikeAPaintedOne() throws {
        for flying in [[0], [1], [0, 1]] {
            for steps in [7, 12, 20, 37, 52] {
                try compare(steps, in: views([grid, grid]), carried: min(steps, 38) - 8, "\(flying)") { step, stage in
                    if step == 0 { stage.show(8) }
                    for (index, screen) in flying.enumerated() where step == 2 + 10 * index { stage.zoom(5, in: screen) }
                }
            }
        }
    }

    func testAZoomThatStartsWithATapInAViewIsKept() throws {
        let source = tiles("").replacingOccurrences(of: "{ picked = n }", with: "{ withAnimation(0.3) { columns = 5 } }")
        for steps in [7, 8, 9, 14, 20, 30, 46] {
            try compare(steps, in: views([source]), carried: min(steps, 40) - 10) { step, stage in
                let point = CGPoint(x: 120, y: 40)
                if step == 2 { stage.root.down(point, button: 0, clicks: 1, modifiers: 0) }
                if step == 5 { stage.root.up(point, button: 0, clicks: 1, modifiers: 0) }
            }
        }
    }

    func testACaretInAViewBlinksBesideAZoomInAnotherView() throws {
        let field = "state name = \"Loom\"\nTextField(\"Name\", text: $name).id(\"name\").fillWidth()"
        for steps in [11, 30, 62, 80, 124] {
            try compare(steps, in: views([grid, field]), carried: steps - 16) { step, stage in
                if step == 0 { XCTAssertTrue(stage.screens[1].focus(on: "name")) }
                if step == 2 { stage.zoom(5, 0.6) }
            }
        }
    }

    func testPhotosOfAViewThatArriveDuringAZoomAreShown() throws {
        let source = tiles("Image(\"peer:\\(n)\").contentMode(\"fill\").fillWidth().fillHeight()"), photos = Photos()
        for steps in [8, 9, 10, 14, 15, 24, 44] {
            let shown = try compare(steps, in: views([source], photos), carried: min(steps, 38) - 12) { step, stage in
                if step == 0 { photos.deliver() }
                if step == 2 { stage.zoom(2) }
                if step == 8 { photos.deliver { $0 % 2 == 0 } }
                if step == 13 { photos.deliver() }
            }
            let missing = try play(views([source], photos), steps, carries: true) { step, stage in
                if step == 0 { photos.deliver() }
                if step == 2 { stage.zoom(2) }
            }
            if steps > 8 { XCTAssertNotEqual(shown.carried.picture, missing.picture, "step \(steps)") }
        }
    }

    func testAViewThatComesOrGoesDuringAZoomIsShown() throws {
        for steps in [9, 10, 14, 19, 20, 30, 42] {
            try compare(steps, in: views([grid, tiles("")]), carried: min(steps, 38) - 8, "hidden") { step, stage in
                if step == 0 { stage.show(8) }
                if step == 2 { stage.zoom(5) }
                if step == 8 || step == 18 { stage.views[1].isHidden = step == 8 }
            }
            try compare(steps, in: views([grid, tiles("")]), carried: min(steps, 38) - 8, "removed") { step, stage in
                if step == 0 { stage.show(8) }
                if step == 2 { stage.zoom(5, in: 1) }
                if step == 8 { stage.views[0].removeFromSuperview() }
                if step == 18 { stage.desk?.window.root.addSubview(stage.views[0]) }
            }
        }
    }

    func testAZoomBesideAViewThatCannotBeKeptIsPaintedUntilItCan() throws {
        for steps in [9, 14, 20, 30, 60] {
            try compare(steps, in: views([grid, tiles("")]), carried: min(steps, 38) - 14, "pressed") { step, stage in
                let point = CGPoint(x: 120, y: 200)
                if step == 0 { stage.show(8) }
                if step == 2 { stage.zoom(5) }
                if step == 5 { stage.root.down(point, button: 0, clicks: 1, modifiers: 0) }
                if step == 9 { stage.root.up(point, button: 0, clicks: 1, modifiers: 0) }
            }
            try compare(steps, in: views([grid, "Rect().fill(\"accent\").fillWidth().fillHeight().blend(\"multiply\")"]), carried: min(steps, 38) - 16, "blended") { step, stage in
                if step == 0 { stage.show(8) }
                if step == 2 { stage.zoom(5) }
                if step == 12 { stage.views[1].removeFromSuperview() }
            }
        }
    }
    #endif
}
