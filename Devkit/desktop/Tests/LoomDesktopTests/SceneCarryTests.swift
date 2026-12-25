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
        var screen: Screen?
        var shown: [Screen] { screen.map { [$0] } ?? [] }
        var stage: DesktopStage? { nil }
        private(set) var cursor: UInt32?

        init(_ screen: Screen) { self.screen = screen }

        func show(cursor: UInt32) {
            self.cursor = cursor
            loom_cursor(cursor)
        }

        func perform<T>(_ work: () throws -> T) rethrows -> T { try work() }
        func retitle(_ title: String) {}
        func dragFiles(_ paths: [String], from screen: Screen, picture: () -> (FlightPicture, CGRect)?) -> Bool { false }
    }

    private struct Film {
        let frame: (Double) -> Void
        let click: () -> Void
        let step: (Int) -> Bool
    }

    private final class Album {
        private var photos: [String: UInt32] = [:]
        private var waiting: [(photo: UInt32, side: Int, name: String)] = []
        private(set) var delivered = 0
        var isReady: (Int) -> Bool = { _ in true }
        var hidesPhoto = false

        func picture(_ name: String, _ size: CGSize) -> HostPicture {
            let side = Int(max(size.width, size.height).rounded()), key = "\(name):\(side)"
            if let known = photos[key] { return HostPicture(id: known) }
            let photo = loom_image_create()
            photos[key] = photo
            waiting.append((photo, side, name))
            return HostPicture(id: photo)
        }

        func deliver() {
            let ready = waiting.filter { isReady($0.side) }
            for (photo, side, name) in ready {
                let pixel = [UInt8(truncatingIfNeeded: side &* 53), UInt8(truncatingIfNeeded: name.utf8.reduce(0) { $0 &* 31 &+ Int($1) }), 90, 255]
                let pixels = [pixel, pixel, pixel, pixel].flatMap { $0 }
                XCTAssertTrue(loom_image_show(photo, 2, 2, pixels, pixels.count))
                RenderWindows.current.redraw()
            }
            delivered = ready.count
            waiting.removeAll { isReady($0.side) }
        }

        func close() { photos.values.forEach(loom_image_close) }
    }

    private final class Stage {
        let root: Screen
        var screens: [Screen]
        let photo = loom_image_create()
        let album = Album()
        var size: CGSize
        var ahead = 0.0
        var click: (() -> Void)?
        var screen: Screen { screens[0] }
        #if LOOM_PORTABLE
        var views: [LoomView] = []
        var desk: DesktopStage?
        #endif

        init(_ root: Screen, showing screens: [Screen], _ size: CGSize) { (self.root, self.screens, self.size) = (root, screens, size) }

        func zoom(_ columns: Int, _ animation: Double = 0.15, in screen: Int = 0) { screens[screen].change(animation) { $0.set("columns", .int(columns)) } }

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
        var picture = Data()
        var painted = 0
        var replayed = 0
        var cursor: UInt32?
    }

    private typealias Opening = (CGSize) throws -> Stage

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
                                        { _, _, _, _, _, _ in SceneCarryTests.film?.click() }, { _, _, _, _, _ in }, { _, _, _ in }, { SceneCarryTests.film?.step(Int($0)) ?? false }))
        return try Data(contentsOf: file)
    }

    private func alone(_ source: String) -> Opening {
        { size in
            let screen = try Screen(document: LoomCompiler.compile(source), title: "", size: size, state: [:])
            return Stage(screen, showing: [screen], size)
        }
    }

    private func page(_ source: String) -> Opening {
        { size in
            let window = try Screen(document: LoomCompiler.compile("Media(\"content\").fillWidth().fillHeight()"), title: "", size: size, state: [:])
            let screen = try Screen(document: LoomCompiler.compile(source), title: "", size: size, state: [:])
            window.embedded = { $0 == "content" ? screen : nil }
            return Stage(window, showing: [screen], size)
        }
    }

    private func play(_ open: Opening, _ steps: Int, carries: Bool, _ act: (Int, Stage) -> Void) throws -> Shown {
        let size = CGSize(width: 240, height: 320), stage = try open(size), screen = stage.root, photo = stage.photo, album = stage.album
        defer {
            loom_image_close(photo)
            album.close()
        }
        var time = 0.0, painted = 0
        for shown in stage.screens {
            let host = shown.images.host
            shown.images.host = { name, size in name.hasPrefix("photo") ? album.hidesPhoto ? nil : HostPicture(id: photo) : name == "film" ? HostPicture(id: photo, next: 1.0 / 30) : name.hasPrefix("album:") ? album.picture(name, size) : host?(name, size) }
            shown.clock.uptime = { time }
        }
        screen.clock.uptime = { time }
        #if LOOM_PORTABLE
        LoomHostMotion.now = { time }
        #endif
        _ = Desktop.main
        let outer = RenderWindows.current, window = Window(screen)
        RenderWindows.current = window
        defer { RenderWindows.current = outer }
        return try withoutActuallyEscaping(act) { act in
            let picture = try self.picture(size, Film(frame: { scale in
                painted += 1
                _ = screen.frame(stage.size, scale: scale, time: time)
            }, click: {
                stage.click?()
                stage.click = nil
            }, step: { step in
                guard step < steps else { return false }
                time = Double(step + 1) / 120 + stage.ahead
                if step == 0 { stage.screens.forEach { $0.finishOpening() } }
                if !carries { loom_carry_halt() }
                album.deliver()
                act(step, stage)
                loom_host_send_frame(time)
                if stage.click != nil {
                    loom_host_send_mouse(2, 100, 100, false, 1)
                    if carries { loom_host_send_frame(time) }
                }
                return true
            }))
            return Shown(picture: picture, painted: painted, replayed: stage.screen.painter.replayed, cursor: window.cursor)
        }
    }

    @discardableResult
    private func compare(_ steps: ClosedRange<Int>, of source: String? = nil, in open: Opening? = nil, carried least: Int, _ name: String = "", _ act: (Int, Stage) -> Void) throws -> (carried: Shown, painted: Shown) {
        let open = open ?? alone(source ?? grid)
        var carried = Shown(), painted = Shown()
        for step in steps {
            (carried, painted) = (try play(open, step, carries: true, act), try play(open, step, carries: false, act))
            guard carried.picture == painted.picture else {
                XCTFail("\(name) differs after step \(step)")
                return (carried, painted)
            }
        }
        XCTAssertGreaterThanOrEqual(painted.painted - carried.painted, least, name)
        return (carried, painted)
    }

    private func wheel(_ stage: Stage, _ dy: Double, at y: Double = 100) { stage.screen.scroll(CGPoint(x: 100, y: y), dx: 0, dy: dy, precise: true) }

    func testACarriedZoomLooksLikeAPaintedOne() throws {
        for (from, to) in [(3, 5), (5, 3), (4, 2)] {
            try compare(1...24, carried: 14, "\(from) to \(to)") { step, stage in
                if step == 0 {
                    stage.show(8)
                    stage.zoom(from, 0)
                }
                if step == 2 { stage.zoom(to) }
            }
        }
    }

    func testTheClockMovesOnInACarriedFrame() throws {
        try compare(18...18, carried: 12) { step, stage in
            if step == 2 { stage.zoom(5) }
            if step > 2 { XCTAssertEqual(stage.screen.clock.advanced, Double(step) / 120, accuracy: 1e-9) }
        }
    }

    func testATileWhoseCornersChangeWithoutPaintingThemIsCarried() throws {
        let tile = ".aspect(1).cornerRadius(6)"
        XCTAssertTrue(grid.contains(tile))
        let source = grid.replacingOccurrences(of: tile, with: ".aspect(1).cornerRadius(columns < 4 ? 6 : 2).animation(.snappy)")
        for (from, to) in [(3, 5), (5, 3)] {
            try compare(1...20, of: source, carried: 13, "\(from) to \(to)") { step, stage in
                if step == 0 {
                    stage.show(8)
                    stage.zoom(from, 0)
                }
                if step == 2 { stage.zoom(to) }
            }
        }
    }

    func testAZoomGoesOnAfterFramesThatNobodySaw() throws {
        for (missed, asks, least) in [(0.05, false, 16), (0.05, true, 14), (0.4, false, 5), (0.4, true, 4)] {
            try compare(3...24, carried: least, "missed \(missed), asks \(asks)") { step, stage in
                if step == 0 { stage.show(8) }
                if step == 2 { stage.zoom(5, 0.2) }
                if step == 8 {
                    stage.ahead = missed
                    if asks { RenderWindows.current.redraw() }
                }
            }
        }
    }

    func testAWindowThatClosesDuringAZoomLetsItsScreenGo() throws {
        let size = CGSize(width: 240, height: 320)
        _ = Desktop.main
        let outer = RenderWindows.current
        defer { RenderWindows.current = outer }
        func play(closesAt closing: Int, asks: Bool, arrives: Bool) throws -> Data {
            weak var left: Screen?
            var time = 0.0, painted = 0, paintedAfter = 0, window: Window?
            let photo = loom_image_create()
            defer { loom_image_close(photo) }
            try {
                let screen = try Screen(document: LoomCompiler.compile(grid), title: "", size: size, state: [:])
                screen.images.host = { name, _ in name.hasPrefix("photo") ? HostPicture(id: photo) : nil }
                screen.clock.uptime = { time }
                (left, window) = (screen, Window(screen))
            }()
            RenderWindows.current = try XCTUnwrap(window)
            let shown = try picture(size, Film(frame: { scale in
                painted += 1
                if window?.screen == nil { paintedAfter += 1 }
                _ = window?.screen?.frame(size, scale: scale, time: time)
            }, click: {}, step: { step in
                guard step < 16 else { return false }
                time = Double(step + 1) / 120
                if step == 0 { window?.screen?.finishOpening() }
                if step == 2 { window?.screen?.change(0.3) { $0.set("columns", .int(5)) } }
                if step == closing {
                    window?.screen = nil
                    XCTAssertNil(left, "closed at \(closing)")
                    if arrives { XCTAssertTrue(loom_image_show(photo, 2, 2, [UInt8](repeating: 200, count: 16), 16)) }
                    if asks { RenderWindows.current.redraw() }
                }
                loom_host_send_frame(time)
                return true
            }))
            if closing < 16 { XCTAssertGreaterThan(paintedAfter, 0, "closed at \(closing)") } else { XCTAssertLessThan(painted, 14) }
            return shown
        }
        let empty = try play(closesAt: 0, asks: true, arrives: false), whole = try play(closesAt: 16, asks: false, arrives: false)
        XCTAssertNotEqual(empty, whole)
        for closing in [3, 4, 5, 9, 14] {
            for (asks, arrives) in [(false, false), (true, false), (false, true)] {
                XCTAssertEqual(try play(closesAt: closing, asks: asks, arrives: arrives), empty, "closed at \(closing), asks \(asks), arrives \(arrives)")
            }
        }
    }

    func testAZoomInterruptedAtAnyMomentLooksLikeAPaintedOne() throws {
        var carried = 0
        for seed in 1...8 {
            var chance = Chance(state: UInt64(seed)), acts: [Int: (Stage) -> Void] = [0: { $0.show(8) }], at = 3
            if seed % 2 == 0 { acts[1] = { self.wheel($0, -400) } }
            while at < 34 {
                let columns = 2 + Int(chance.unit() * 5), dy = chance.unit() * 200 - 110, choice = chance.unit()
                acts[at] = { stage in
                    if choice < 0.7 { stage.zoom(columns) }
                    if choice > 0.5 { self.wheel(stage, dy) }
                }
                at += 1 + Int(chance.unit() * 12)
            }
            let shown = try compare(1...38, carried: 0, "seed \(seed)") { acts[$0]?($1) }
            carried += shown.painted.painted - shown.carried.painted
        }
        XCTAssertGreaterThanOrEqual(carried, 40)
    }

    func testAWheelDuringAZoomMovesTheKeptScene() throws {
        for (dy, change, least) in [(-6.0, false, 16), (-14, true, 23), (-30, false, 13)] {
            try compare(1...30, carried: least, "wheel \(dy), change \(change)") { step, stage in
                if step == 0 { stage.show(8) }
                if step == 2 { stage.zoom(5) }
                if step >= 6, step < 12 { wheel(stage, dy) }
                if change, step == 12 { stage.zoom(4) }
            }
        }
    }

    func testAPointerThatOnlyChangesTheCursorDuringAZoomAsksForNoFrame() throws {
        let source = tiles("Rect().fill(\"surface\").cursor(\"pointer\").fillWidth().fillHeight()"), point = CGPoint(x: 100, y: 100)
        for (name, act) in [("wheel", { self.wheel($0, -6) }), ("move", { $0.screen.move(point, held: false) })] as [(String, (Stage) -> Void)] {
            let shown = try compare(1...12, of: source, carried: 8, name) { step, stage in
                if step == 2 { stage.zoom(5) }
                if step == 6 { act(stage) }
            }
            XCTAssertEqual(shown.carried.cursor, CursorName.kind("pointer"), name)
            XCTAssertEqual(shown.painted.cursor, CursorName.kind("pointer"), name)
        }
    }

    func testRowsThatAWheelBuildsWhileTheirListFliesAreShown() throws {
        let source = """
        state columns = 3
        VStack(spacing: 0) {
            Rect().fill("red").fillWidth().frame(height: columns == 3 ? 10 : 160)
            ScrollView {
                LazyGrid(columns: 3, spacing: 2, cellHeight: 22) { for n in range(300) key n { Rect().fill(n % 2 == 0 ? "accent" : "red").fillWidth().fillHeight() } }
            }.fillWidth().fillHeight()
        }.fillWidth().fillHeight()
        """
        for dy in [-12.0, -15, -18] {
            try compare(4...24, of: source, carried: 6, "wheel \(dy)") { step, stage in
                if step == 2 { wheel(stage, -1, at: 250) }
                if step == 4 { stage.zoom(5, 0.3) }
                if step >= 5, step < 15 { wheel(stage, step < 8 ? -60 : dy, at: 250) }
            }
        }
    }

    func testRowsThatAWheelBuildsDuringAZoomAreShownWhenALaterStepBringsThemIn() throws {
        for (part, least) in [("", 20), ("Rect().fill(\"red\").frame(width: 20, height: 20).offset(y: -200)", 20), ("if n > 54 { Rect().fill(\"red\").fillWidth().fillHeight().blur(40) }", 3)] {
            let source = """
            state columns = 3
            ScrollView {
                LazyGrid(columns: columns, spacing: 2, cellHeight: 46) {
                    for n in range(60) key n {
                        ZStack(alignment: .topLeading) {
                            Rect().fill("accent").fillWidth().fillHeight()
                            \(part)
                        }.fillWidth().fillHeight()
                    }
                }
            }.fillWidth().fillHeight().background(.background)
            """
            try compare(6...30, of: source, carried: least, part) { step, stage in
                if step == 2 { stage.zoom(5, 0.3) }
                if step >= 6, step < 14 { wheel(stage, -40) }
            }
        }
    }

    func testAPartOfATileThatLeftTheWindowFliesWhenAWheelBringsTheTileBack() throws {
        let source = """
        state columns = 5
        state picked = -1
        ScrollView {
            VStack(spacing: 0) {
                Rect().fill("red").fillWidth().frame(height: columns == 3 ? 400 : 10)
                for n in range(12) key n {
                    ZStack { Rect().fill(picked < 0 ? "accent" : "red").fillWidth().fillHeight() }.clip().frame(width: 100, height: columns == 3 ? 60 : 30)
                }
                Rect().fill("red").fillWidth().frame(height: 600)
            }
        }.fillWidth().fillHeight().background(.background)
        """
        for turn in [16, 22] {
            for picks in [false, true] {
                try compare(turn + 1...turn + 8, of: source, carried: 10, "turn \(turn), picks \(picks)") { step, stage in
                    if step == 2 { stage.zoom(3, 0.3) }
                    guard step == turn else { return }
                    wheel(stage, -200)
                    stage.screen.change(0.2) {
                        $0.set("columns", .int(5))
                        if picks { $0.set("picked", .int(1)) }
                    }
                }
            }
        }
    }

    func testPhotosAreAskedForInTheSameStepAsInAPaintedZoom() throws {
        let source = tiles("Image(\"album:\\(n)\").contentMode(\"fill\").fillWidth().fillHeight()")
        for (from, to) in [(3, 5), (5, 3), (2, 5)] {
            try compare(1...36, of: source, carried: 20, "\(from) to \(to)") { step, stage in
                if step == 0 { stage.zoom(from, 0) }
                if step == 3 { stage.zoom(to, 0.3) }
            }
        }
    }

    func testAWheelDuringAZoomAsksForThePhotosOfTheTilesItKeepsInside() throws {
        let source = tiles("Image(\"album:\\(n)\").contentMode(\"fill\").fillWidth().fillHeight()")
        for (dy, least) in [(-8.0, 31), (-14, 31), (-30, 30)] {
            try compare(1...36, of: source, carried: least, "wheel \(dy)") { step, stage in
                if step == 0 { stage.zoom(5, 0) }
                if step == 3 { stage.zoom(3, 0.3) }
                if step >= 7, step < 14 { wheel(stage, dy) }
            }
        }
    }

    func testPhotosThatArriveAfterAWheelBroughtTheirTilesInAreShown() throws {
        let source = tiles("Image(\"album:\\(n)\").contentMode(\"fill\").fillWidth().fillHeight()")
        let orders: [(String, (Int) -> Bool)] = [("the old size first", { $0 < 60 }), ("the new size first", { $0 > 60 })]
        for (name, isFirst) in orders {
            try compare(8...36, of: source, carried: 16, name) { step, stage in
                if step == 0 {
                    stage.album.isReady = { _ in false }
                    stage.zoom(5, 0)
                }
                if step == 3 { stage.zoom(3, 0.3) }
                if step >= 7, step < 14 { wheel(stage, -14) }
                if step == 18 { stage.album.isReady = isFirst }
                if step == 23 { stage.album.isReady = { _ in true } }
            }
        }
    }

    func testATileThatLeavesDuringAZoomIsCarriedWhenAWheelBringsItBack() throws {
        let source = tiles("Image(\"album:\\(n)\").contentMode(\"fill\").fillWidth().fillHeight()\nif n % 2 == 0 { Circle().fill(.white).frame(width: 9, height: 9) }")
        for (name, isLate, least) in [("photos", false, 38), ("photos that arrive late", true, 34)] {
            try compare(28...46, of: source, carried: least, name) { step, stage in
                if step == 0 {
                    stage.album.isReady = { _ in !isLate }
                    stage.zoom(5, 0)
                }
                if step == 3 { stage.zoom(3, 0.5) }
                if step >= 28, step < 32 { wheel(stage, -40) }
                if step == 37 { stage.album.isReady = { _ in true } }
            }
        }
    }

    func testAPictureThatIsNotDrawnOutsideTheWindowIsShownWhenItFliesIn() throws {
        func list(_ content: String) -> String {
            """
            state columns = 3
            ScrollView {
                VStack(spacing: 0) {
                    Rect().fill("red").fillWidth().frame(height: columns == 3 ? 900 : 40)
                    \(content)
                }
            }.fillWidth().fillHeight().background(.background)
            """
        }
        let empty = try play(alone(list("")), 30, carries: false) { step, stage in if step == 2 { stage.zoom(5, 0.3) } }
        for content in ["MetalView(\"gradient\")", "MetalView(\"blob\", \"red\", [7], animated: true)", "Rect().fill(\"red\").alphaMorphology(radius: 2, color: \"#0000FF\")",
                        "VoiceBlob(level: 0.5, animated: true)", "Particles(engine: \"spritekit\", size: 12, velocity: 0, lifetime: 100, birthRate: 40)",
                        "Slider(0.5, min: 0, max: 1, lineWidth: 8).linear([:]).playback([\"duration\": 1])",
                        "ZStack(alignment: .leading) { Rect().fill(\"red\").frame(width: 20, height: 20).keyframes(x: [0, 120], duration: 1, curve: \"linear\") }.clip()", "Scene3D(camera: .ortho(size: 4, position: [0, 0, 10], target: [0, 0, 0])) { Mesh(.box) }"] {
            let shown = try compare(14...30, of: list("\(content).fillWidth().frame(height: 60)"), carried: 8, content) { step, stage in
                if step == 2 { stage.zoom(5, 0.3) }
            }
            XCTAssertNotEqual(shown.painted.picture, empty.picture, content)
        }
    }

    func testWhatWaitsInALayerComesInWithTheLayer() throws {
        let source = """
        state columns = 3
        ScrollView {
            VStack(spacing: 0) {
                Rect().fill("red").fillWidth().frame(height: columns == 3 ? 900 : 40)
                VStack(spacing: 10) {
                    Rect().fill("accent").fillWidth().frame(height: 60)
                    Rect().fill("red").fillWidth().frame(height: 60)
                }.fillWidth().opacity(0.5)
            }
        }.fillWidth().fillHeight().background(.background)
        """
        try compare(3...40, of: source, carried: 6) { step, stage in
            if step == 2 { stage.zoom(5, 0.3) }
        }
    }

    func testAZoomUnderABlurredBarIsKeptOnceTheBarIsGone() throws {
        let bar = "if shown { HStack { Text(\"Bar\").font(size: 14); Spacer() }.frame(height: 48).fillWidth().backdrop(blur: 24, saturation: 1.8).cornerRadius(24) }"
        let zoomed = grid.replacingOccurrences(of: "state columns = 3\n", with: "").replacingOccurrences(of: ".background(.background)", with: "")
        let source = "state columns = 3\nstate shown = true\nZStack(alignment: .bottom) {\n\(zoomed)\n\(bar)\n}.fillWidth().fillHeight().background(.background)"
        try compare(3...44, of: source, carried: 20) { step, stage in
            if step == 0 { stage.show(8) }
            if step == 2 { stage.zoom(5, 0.3) }
            if step == 10 { stage.screen.change(0) { $0.set("shown", .bool(false)) } }
        }
    }

    func testABarThatFadesDuringAZoomLooksLikeAPaintedOne() throws {
        try compare(5...46, carried: 24) { step, stage in
            if step == 0 { stage.show(8) }
            if step == 3 { wheel(stage, -30) }
            if step == 5 { stage.ahead = 0.88 }
            if step == 6 { stage.zoom(5, 0.3) }
        }
    }

    func testAWheelDuringAFlightBesideStandingRowsLooksLikeAPaintedOne() throws {
        try compare(3...28, of: list("Rect().fill(\"accent\").frame(width: columns == n ? 90 : 20, height: 20)"), carried: 0) { step, stage in
            if step == 3 { stage.zoom(3, 0) }
            if step == 5 { stage.zoom(5) }
            if step >= 8, step < 14 { wheel(stage, -20) }
        }
    }

    func testAPhotoThatArrivesDuringAZoomIsShown() throws {
        let shown = try compare(1...24, carried: 13) { step, stage in
            if step == 2 { stage.zoom(5) }
            if step == 7 { stage.show(8) }
        }
        let missing = try play(alone(grid), 24, carries: true) { step, stage in if step == 2 { stage.zoom(5) } }
        XCTAssertNotEqual(shown.carried.picture, missing.picture)
    }

    func testAChangeThatComesWithNewPhotosIsShown() throws {
        let source = tiles("Image(n % 4 == 0 ? \"photo:0\" : \"album:\\(n)\").contentMode(\"fill\").fillWidth().fillHeight()\nif picked == n { Circle().fill(.white).frame(width: 9, height: 9) }")
        let changes: [(name: String, least: Int, act: (Stage) -> Void)] = [
            ("another photo", 8, { $0.show(5) }),
            ("no photo", 8, { stage in
                stage.album.hidesPhoto = true
                RenderWindows.current.redraw()
            }),
            ("a tile", 8, { stage in stage.screen.change(0) { $0.set("picked", .int(1)) } }),
            ("theme", 4, { stage in
                stage.screen.repaint(dark: true)
                RenderWindows.current.redraw()
            })
        ]
        func film(_ change: ((Stage) -> Void)?) -> (Int, Stage) -> Void {
            { step, stage in
                if step == 0 { stage.show(8) }
                if step == 2 {
                    stage.zoom(5)
                    stage.album.isReady = { _ in false }
                }
                if step == 6 { stage.album.isReady = { _ in true } }
                guard step == 7 else { return }
                XCTAssertGreaterThan(stage.album.delivered, 0)
                change?(stage)
            }
        }
        let same = try play(alone(source), 24, carries: true, film(nil))
        for change in changes {
            let shown = try compare(1...24, of: source, carried: change.least, change.name, film(change.act))
            XCTAssertNotEqual(shown.carried.picture, same.picture, change.name)
        }
    }

    func testAThemeOrASizeThatChangesDuringAZoomIsShown() throws {
        let changes: [(String, Int, (Stage) -> Void)] = [("theme", 4, { $0.screen.repaint(dark: true) }), ("size", 3, { $0.size.width = 200 })]
        for (name, least, change) in changes {
            let shown = try compare(1...24, carried: least, name) { step, stage in
                if step == 0 { stage.show(8) }
                if step == 2 { stage.zoom(5) }
                if step == 7 {
                    change(stage)
                    RenderWindows.current.redraw()
                }
            }
            let kept = try play(alone(grid), 24, carries: true) { step, stage in
                if step == 0 { stage.show(8) }
                if step == 2 { stage.zoom(5) }
            }
            XCTAssertNotEqual(shown.carried.picture, kept.picture, name)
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

    private func disturb(_ source: String, _ name: String, in steps: ClosedRange<Int> = 1...30, carried least: Int = 4, _ act: @escaping (Int, Stage) -> Void) throws {
        try compare(steps, of: source, carried: least, name) { step, stage in
            if step == 0 { stage.show(8) }
            if step == 2 { stage.zoom(5) }
            act(step, stage)
        }
    }

    func testATapDuringAZoomIsShown() throws {
        for (x, y) in [(120.0, 40.0), (40.0, 250.0)] {
            try disturb(tiles(""), "tap") { step, stage in
                let point = CGPoint(x: x, y: y)
                if step == 6 { stage.screen.down(point, button: 0, clicks: 1, modifiers: 0) }
                if step == 9 { stage.screen.up(point, button: 0, clicks: 1, modifiers: 0) }
            }
        }
    }

    func testAZoomIsKeptAgainAfterATap() throws {
        try compare(5...44, of: tiles(""), carried: 24) { step, stage in
            let point = CGPoint(x: 120, y: 40)
            if step == 2 { stage.zoom(5, 0.3) }
            if step == 5 { stage.screen.down(point, button: 0, clicks: 1, modifiers: 0) }
            if step == 9 { stage.screen.up(point, button: 0, clicks: 1, modifiers: 0) }
        }
    }

    func testAPressedTileFadesBetweenTheShapesThatFlyOverAndUnderIt() throws {
        for width in ["160", "columns * 32"] {
            let source = """
            state columns = 3
            state picked = 0
            ZStack(alignment: .topLeading) {
                Rect().fill("red").frame(width: columns * 40, height: 60)
                ZStack {
                    Rect().fill("accent").fillWidth().fillHeight()
                    Circle().fill(.white).frame(width: 40, height: 40)
                }.frame(width: \(width), height: 80).onTap { picked = 1 }
                Rect().fill("#0000ff").frame(width: 20, height: columns * 30)
            }.fillWidth().fillHeight().background(.background)
            """
            try compare(3...44, of: source, carried: 24, width) { step, stage in
                let point = CGPoint(x: 60, y: 40)
                if step == 2 { stage.zoom(5, 0.3) }
                if step == 5 { stage.screen.down(point, button: 0, clicks: 1, modifiers: 0) }
                if step == 9 { stage.screen.up(point, button: 0, clicks: 1, modifiers: 0) }
            }
        }
    }

    func testATextOfAnotherSizeInAPressedTileIsShown() throws {
        let source = """
        state columns = 3
        state picked = 0
        ZStack(alignment: .topLeading) {
            Rect().fill("red").frame(width: columns * 40, height: 60)
            ZStack {
                Rect().fill("accent").fillWidth().fillHeight()
                Text("Loom").font(size: 17).color(.white).scale(1.32)
            }.frame(width: 160, height: 80).onTap { picked = 1 }
        }.fillWidth().fillHeight().background(.background)
        """
        try compare(12...46, of: source, carried: 30) { step, stage in
            let point = CGPoint(x: 60, y: 40)
            if step == 2 { stage.zoom(5, 0.5) }
            if step == 5 { stage.screen.down(point, button: 0, clicks: 1, modifiers: 0) }
            if step == 9 { stage.screen.up(point, button: 0, clicks: 1, modifiers: 0) }
        }
    }

    func testAPartOfAPressedTileThatLeftTheWindowDoesNotFlyOnWhenItComesBack() throws {
        let source = """
        state columns = 3
        state picked = 0
        ZStack(alignment: .topLeading) {
            Rect().fill("red").frame(width: columns * 40, height: 60)
            ZStack(alignment: .topLeading) {
                Rect().fill("accent").fillWidth().fillHeight()
                ZStack(alignment: .topLeading) { Rect().fill(.white).frame(width: columns * 30, height: 40) }
                    .frame(width: 160, height: 60).clip().margin(top: columns == 5 ? 1000 : 0)
            }.frame(width: 160, height: 80).onTap { picked = 1 }
        }.fillWidth().fillHeight().background(.background)
        """
        try compare(16...40, of: source, carried: 20) { step, stage in
            let point = CGPoint(x: 60, y: 70)
            if step == 2 { stage.zoom(5, 0.5) }
            if step == 5 { stage.screen.down(point, button: 0, clicks: 1, modifiers: 0) }
            if step == 9 { stage.screen.up(point, button: 0, clicks: 1, modifiers: 0) }
            if step == 24 { stage.zoom(4, 0) }
        }
    }

    func testAPointerThatHoversOverMovingTilesIsShown() throws {
        let tile = "Rect().fill(\"surface\").hoverColor(\"#0000ff\").fillWidth().fillHeight().margin(6)"
        try disturb(tiles(tile), "hover", in: 4...16) { step, stage in
            if step >= 5, step % 5 == 0 { stage.screen.move(CGPoint(x: 20 + step * 5, y: 60 + step * 3), held: false) }
        }
        try disturb(tiles(tile), "still pointer", in: 4...16) { step, stage in
            if step == 1 { stage.screen.move(CGPoint(x: 100, y: 100), held: false) }
        }
    }

    func testTilesThatLeaveAndComeBackDuringAZoomAreShown() throws {
        try disturb(tiles("if shown || n % 3 > 0 { Circle().fill(.white).frame(width: 9, height: 9) }"), "content") { step, stage in
            if step == 6 { stage.screen.change(0) { $0.set("shown", .bool(false)) } }
            if step == 12 { stage.screen.change(0) { $0.set("shown", .bool(true)) } }
        }
        try disturb(tiles(""), "columns") { step, stage in
            if step == 6 { stage.zoom(2) }
            if step == 10 { stage.zoom(5) }
            if step == 14 { stage.zoom(3) }
        }
    }

    func testACaretBlinksBesideAZoom() throws {
        try compare(1...28, of: tiles("", above: "TextField(\"Name\", text: $name).id(\"name\").fillWidth()"), carried: 13) { step, stage in
            if step == 0 { XCTAssertTrue(stage.screen.focus(on: "name")) }
            if step == 1 { stage.ahead = 0.4 }
            if step == 2 { stage.zoom(5) }
        }
    }

    func testAVideoInATileKeepsPlayingDuringAZoom() throws {
        try disturb(tiles("if n % 2 == 0 { Image(\"film\").contentMode(\"fill\").fillWidth().fillHeight() }"), "video") { step, stage in
            if step % 4 == 0 { stage.show(UInt32(4 + step / 4)) }
        }
    }

    func testASpinnerTurnsBesideAZoom() throws {
        let spinner = "Spinner().frame(width: 24, height: 24)", places = [("in a tile", tiles("if n % 3 == 0 { \(spinner) }")), ("above", tiles("", above: spinner)), ("in the last tiles", tiles("if n > 20 { \(spinner) }"))]
        for (name, source) in places {
            try compare(1...40, of: source, carried: 0, name) { step, stage in
                if step == 2 { stage.zoom(5, 0.3) }
            }
        }
    }

    func testTextsPagesAndViewsThatChangeDuringAZoomAreShown() throws {
        let page = "ZStack { if shown { Rect().fill(\"red\").frame(width: 30, height: 20).id(\"old\") } else { Rect().fill(.white).frame(width: 30, height: 20).id(\"new\") } }"
        let contents = ["Text(shown ? \"One\" : \"Two\").font(size: 9).contentTransition(\"push\")", "Text(shown ? \"One\" : \"Two\").font(size: 9).contentTransition(\"fade\")", "Text(shown ? \"1\" : \"25\").font(size: 9).counter()",
                        page + ".contentTransition(\"push\")", page + ".contentTransition(\"fade\")", "if shown { Circle().fill(.white).frame(width: 20, height: 20) }",
                        "if !shown { Circle().fill(.white).frame(width: 20, height: 20).transition(\"opacity\") }"]
        for content in contents {
            for animation in [0, 0.1] {
                try compare(7...34, of: tiles(content), carried: 0, "\(content) \(animation)") { step, stage in
                    if step == 2 { stage.zoom(5, 0.3) }
                    if step == 7 { stage.screen.change(animation) { $0.set("shown", .bool(false)) } }
                }
            }
        }
    }

    func testRowsWithATransitionThatAWheelBuildsDuringAZoomEnterInTheSameStep() throws {
        for modifier in ["", ".transition(\"opacity\")"] {
            let source = tiles("Text(\"\\(n)\").font(size: 9)").replacingOccurrences(of: ".onTap { picked = n }", with: modifier)
            try compare(6...30, of: source, carried: 0, modifier) { step, stage in
                if step == 2 { stage.zoom(5, 0.3) }
                if step >= 6, step < 14 { wheel(stage, -40) }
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

    func testRowsWithPicturesThatStandBesideAFlightAreShown() throws {
        let photo = "Image(\"photo\").contentMode(\"fill\").frame(width: 16, height: 16)", flying = "Rect().fill(\"accent\").frame(width: columns == n ? 90 : 20, height: 20)"
        func replays(beside part: String) throws -> Int {
            let counts = try [6, 12].map { steps in
                try play(alone(list(part + "\n" + flying)), steps, carries: true) { step, stage in
                    if step == 0 { stage.show(8) }
                    if step == 6 { stage.zoom(5) }
                    RenderWindows.current.redraw()
                }.replayed
            }
            return counts[1] - counts[0]
        }
        let plain = try replays(beside: "Rect().fill(\"red\").frame(width: 16, height: 16)")
        XCTAssertGreaterThanOrEqual(plain, 6)
        XCTAssertEqual(try replays(beside: photo), plain)
        for change in [nil, 10] {
            let shown = try compare(3...26, of: list(photo + "\n" + flying), carried: 11, "change \(change ?? 0)") { step, stage in
                if step == 0 { stage.show(8) }
                if step == 6 { stage.zoom(5) }
                if step == change { stage.show(12) }
            }
            XCTAssertGreaterThan(shown.carried.replayed, 0)
        }
    }

    func testAFrameThatIsAskedForDuringAFlightDoesNotEndIt() throws {
        let row = "Image(\"photo\").contentMode(\"fill\").frame(width: columns == n ? 90 : 20, height: 20)"
        try compare(3...28, of: list(row), carried: 10) { step, stage in
            if step == 0 { stage.show(8) }
            if step == 3 { stage.zoom(3, 0) }
            if step == 6 { stage.zoom(5) }
            if step == 10 || step == 14 { RenderWindows.current.redraw() }
        }
    }

    func testRowsAreReplayedBesideAFlight() throws {
        let flying = "Rect().fill(\"accent\").frame(width: columns == n ? 90 : 20, height: 20)"
        for (row, corners, least) in [(flying, "", 12), (flying, ".cornerRadius(5)", 0), (flying + ".opacity(columns == n ? 0.4 : 1)", ".cornerRadius(5)", 0)] {
            for steps in [7...7, 8...28] {
                let shown = try compare(steps, of: list(row, corners), carried: steps.count > 1 ? least : 0) { step, stage in
                    if step == 3 { stage.zoom(3, 0) }
                    if step == 6 { stage.zoom(5) }
                }
                if steps.count == 1 { XCTAssertEqual(shown.carried.replayed, shown.painted.replayed) }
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
        { size in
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
            let stage = Stage(root, showing: try views.map { try XCTUnwrap($0.surface as? Screen) }, size)
            (stage.views, stage.desk) = (views, desk)
            return stage
        }
    }

    func testAZoomInAViewLooksLikeAPaintedOne() throws {
        for (from, to) in [(3, 5), (5, 3)] {
            try compare(1...24, in: views([grid]), carried: 13, "\(from) to \(to)") { step, stage in
                if step == 0 {
                    stage.show(8)
                    stage.zoom(from, 0)
                }
                if step == 2 { stage.zoom(to) }
            }
        }
    }

    func testAZoomThatAClickStartsBetweenTwoFramesMovesFromItsSecondFrameOn() throws {
        for (name, open) in [("alone", alone(grid)), ("in a page", page(grid)), ("in a view", views([grid])), ("beside a view", views([grid, grid]))] {
            try compare(3...8, in: open, carried: 6, name) { step, stage in
                if step == 0 { stage.show(8) }
                if step == 2 { stage.click = { stage.zoom(5) } }
            }
        }
    }

    func testAZoomBesideOtherViewsLooksLikeAPaintedOne() throws {
        for flying in [[0], [1], [0, 1]] {
            try compare(1...32, in: views([grid, grid]), carried: 13, "\(flying)") { step, stage in
                if step == 0 { stage.show(8) }
                for (index, screen) in flying.enumerated() where step == 2 + 7 * index { stage.zoom(5, in: screen) }
            }
        }
    }

    func testAZoomThatStartsWithATapInAViewIsKept() throws {
        let source = tiles("").replacingOccurrences(of: "{ picked = n }", with: "{ withAnimation(0.2) { columns = 5 } }")
        try compare(1...34, in: views([source]), carried: 18) { step, stage in
            let point = CGPoint(x: 120, y: 40)
            if step == 2 { stage.root.down(point, button: 0, clicks: 1, modifiers: 0) }
            if step == 5 { stage.root.up(point, button: 0, clicks: 1, modifiers: 0) }
        }
    }

    func testACaretInAViewBlinksBesideAZoomInAnotherView() throws {
        let field = "state name = \"Loom\"\nTextField(\"Name\", text: $name).id(\"name\").fillWidth()"
        try compare(1...28, in: views([grid, field]), carried: 13) { step, stage in
            if step == 0 { XCTAssertTrue(stage.screens[1].focus(on: "name")) }
            if step == 1 { stage.ahead = 0.4 }
            if step == 2 { stage.zoom(5) }
        }
    }

    func testPhotosOfAViewThatArriveDuringAZoomAreShown() throws {
        let source = tiles("Image(\"peer:\\(n)\").contentMode(\"fill\").fillWidth().fillHeight()"), photos = Photos()
        let shown = try compare(1...26, in: views([source], photos), carried: 10) { step, stage in
            if step == 0 { photos.deliver() }
            if step == 2 { stage.zoom(2) }
            if step == 6 { photos.deliver { $0 % 2 == 0 } }
            if step == 10 { photos.deliver() }
        }
        let missing = try play(views([source], photos), 26, carries: true) { step, stage in
            if step == 0 { photos.deliver() }
            if step == 2 { stage.zoom(2) }
        }
        XCTAssertNotEqual(shown.carried.picture, missing.picture)
    }

    func testThePhotosOfAPressedTileThatArriveWhileItFadesAreShown() throws {
        let photos = Photos(), tile = "HStack(spacing: 0) { for k in range(4) key k { Image(\"peer:\\(n + 100 * k)\").contentMode(\"fill\").fillWidth().fillHeight() } }.fillWidth().fillHeight()"
        let source = tiles(tile).replacingOccurrences(of: "{ picked = n }", with: "{ withAnimation(0.2) { columns = 2 } }")
        func film(isWhole: Bool) -> (Int, Stage) -> Void {
            { step, stage in
                let point = CGPoint(x: 120, y: 40)
                if step == 0 { photos.deliver() }
                if step == 2 { stage.root.down(point, button: 0, clicks: 1, modifiers: 0) }
                if step == 5 { stage.root.up(point, button: 0, clicks: 1, modifiers: 0) }
                if step == 7 { photos.deliver { $0 % 100 != 1 } }
                if isWhole, step > 8, step < 16, step % 2 == 1 { photos.deliver { $0 == 1 + 50 * (step - 9) } }
            }
        }
        let shown = try compare(6...34, in: views([source], photos), carried: 21, "", film(isWhole: true))
        XCTAssertNotEqual(shown.carried.picture, try play(views([source], photos), 34, carries: true, film(isWhole: false)).picture)
    }

    func testAChangeInAnotherViewThatComesWithPhotosIsShown() throws {
        let source = tiles("Image(\"peer:\\(n)\").contentMode(\"fill\").fillWidth().fillHeight()")
        for isFirst in [true, false] {
            let photos = Photos()
            func film(picks: Bool) -> (Int, Stage) -> Void {
                { step, stage in
                    let pick = { stage.screens[1].change(0) { $0.set("picked", .int(1)) } }
                    if step == 0 { photos.deliver() }
                    if step == 2 { stage.zoom(2) }
                    guard step == 7 else { return }
                    if picks, isFirst { pick() }
                    photos.deliver()
                    if picks, !isFirst { pick() }
                }
            }
            let shown = try compare(1...24, in: views([source, tiles("")], photos), carried: 8, "change first \(isFirst)", film(picks: true))
            let same = try play(views([source, tiles("")], photos), 24, carries: true, film(picks: false))
            XCTAssertNotEqual(shown.carried.picture, same.picture)
        }
    }

    func testAViewThatComesOrGoesDuringAZoomIsShown() throws {
        try compare(5...28, in: views([grid, tiles("")]), carried: 10, "hidden") { step, stage in
            if step == 0 { stage.show(8) }
            if step == 2 { stage.zoom(5) }
            if step == 7 || step == 13 { stage.views[1].isHidden = step == 7 }
        }
        try compare(5...28, in: views([grid, tiles("")]), carried: 10, "removed") { step, stage in
            if step == 0 { stage.show(8) }
            if step == 2 { stage.zoom(5, in: 1) }
            if step == 7 { stage.views[0].removeFromSuperview() }
            if step == 13 { stage.desk?.window.root.addSubview(stage.views[0]) }
        }
    }

    func testAViewThatIsLetGoWhileItFliesIsGone() throws {
        weak var left: Screen?
        try compare(5...24, in: views([tiles(""), grid]), carried: 3, "let go") { step, stage in
            if step == 0 { stage.show(8) }
            if step == 2 { stage.zoom(5, in: 1) }
            if step == 9 {
                left = stage.screens[1]
                stage.views[1].removeFromSuperview()
                (stage.views, stage.screens) = ([stage.views[0]], [stage.screens[0]])
            }
            if step == 11 { XCTAssertNil(left) }
        }
    }

    func testAViewThatIsReplacedWhileItFliesShowsTheNewOne() throws {
        for flies in [false, true] {
            try compare(5...28, in: views([tiles(""), grid]), carried: flies ? 10 : 3, "replaced, flies \(flies)") { step, stage in
                if step == 0 { stage.show(8) }
                if step == 2 { stage.zoom(5, in: 1) }
                if step == 9 {
                    let old = stage.views[1], view = LoomView(document: try! LoomCompiler.compile(tiles("")), context: LoomUIContext(theme: .light, localize: { $0 }), frame: old.frame, trust: .app)
                    old.removeFromSuperview()
                    stage.desk?.window.root.addSubview(view)
                    (stage.views[1], stage.screens[1]) = (view, view.surface as! Screen)
                    stage.screens[1].clock.uptime = stage.root.clock.uptime
                }
                if flies, step == 12 { stage.zoom(5, in: 1) }
            }
        }
    }

    func testAZoomBesideAViewThatCannotBeKeptIsPaintedUntilItCan() throws {
        try compare(3...44, in: views([grid, tiles("")]), carried: 24, "pressed") { step, stage in
            let point = CGPoint(x: 120, y: 200)
            if step == 0 { stage.show(8) }
            if step == 2 { stage.zoom(5, 0.3) }
            if step == 5 { stage.root.down(point, button: 0, clicks: 1, modifiers: 0) }
            if step == 9 { stage.root.up(point, button: 0, clicks: 1, modifiers: 0) }
        }
        try compare(3...44, in: views([grid, "Rect().fill(\"accent\").fillWidth().fillHeight().blend(\"multiply\")"]), carried: 22, "blended") { step, stage in
            if step == 0 { stage.show(8) }
            if step == 2 { stage.zoom(5, 0.3) }
            if step == 10 { stage.views[1].removeFromSuperview() }
        }
    }
    #endif
}
