@testable import LoomDesktop
import CLoomHost
import LoomCompiler
import LoomCore
import XCTest

final class RowBandTests: XCTestCase {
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
        XCTAssertTrue(loom_host_capture(file.path, Float(film.size.width), Float(film.size.height), film.scale, { _, _, scale, _ in RowBandTests.film?.frame(Double(scale)) },
                                        { _, _, _, _, _, _ in }, { _, _, _, _, _ in }, { _, _, _ in }, { RowBandTests.film?.step(Int($0)) ?? false }))
        return try Data(contentsOf: file)
    }

    private let source = """
    state items = []
    state picked = []
    state ink = "text"
    state wide = false
    ZStack(alignment: .bottom) {
        ScrollView {
            LazyGrid(columns: wide ? 3 : 4, spacing: 2) {
                for it in items key it.id {
                    if it.header { HStack { Text(it.title).font(size: 12, weight: "semibold") }.padding(h: 8, v: 5).fillWidth().background(.background, opacity: 0.9).section().sticky() }
                    else {
                        ZStack(alignment: .bottomTrailing) {
                            Rect().fill(it.color).fillWidth().fillHeight()
                            if it.kind == 1 { HStack(spacing: 3) { Image("play.fill").color(.white).frame(width: 7, height: 8) Text(it.title).font(size: 9).color(.white) }.padding(h: 4, v: 2).background("#00000080").cornerRadius(6).margin(3) }
                            if it.kind == 2 { Text(it.title).font(size: 10).keyframes(opacity: [1, 0.3, 1], duration: 0.4, repeat: true) }
                            if it.kind == 3 { Text(it.title).font(size: 10).color(ink) }
                            if contains(picked, it.id) { Circle().fill("accent").frame(width: 12, height: 12).transition(.fade) }
                        }.frame(width: "100%").aspect(1)
                    }
                }
            }
        }.fillWidth().fillHeight().id("grid")
        Text("\\(count(picked)) selected").font(size: 12).padding(6).background("surface").cornerRadius(8)
    }.background(.background).color(ink)
    """

    private func items(_ count: Int, edited: Int? = nil, dropped: Int? = nil) -> Value {
        .list((0..<count).filter { $0 != dropped }.map { i in
            .record(["id": .int(i), "header": .bool(i % 17 == 0), "title": .string(i == edited ? "new" : "n \(i)"), "color": .string(["red", "accent", "#336699", "#99cc33"][i % 4]), "kind": .int(i % 5)])
        })
    }

    private func grid(steps: Int, scale: Float, reuses: Bool, pointer: Bool) throws -> (picture: Data, replayed: Int) {
        let size = CGSize(width: 240, height: 260)
        let screen = try Screen(document: LoomCompiler.compile(source), title: "", size: size, state: ["items": items(400)])
        var time = 0.0
        screen.painter.reusesRows = reuses
        screen.clock.uptime = { time }
        let picture = try picture(Film(size: size, scale: scale, frame: { screen.frame(size, scale: $0, time: time) }, step: { step in
            guard step < steps else { return false }
            time = Double(step + 1) / 60
            if step % 12 < 7 { screen.scroll(CGPoint(x: 100, y: 100), dx: 0, dy: [-31, -64, -7.5, -90, -3, -58, 47][step % 7], precise: true) }
            if step % 6 == 3 { screen.change(0.15) { $0.set("picked", .list((0..<step).map { .int($0 * 3 + 1) })) } }
            switch step {
            case 9: screen.change(0) { $0.set("items", self.items(400, edited: 33)) }
            case 11: if pointer { screen.move(CGPoint(x: 120, y: 90), held: false) }
            case 16: screen.change(0) { $0.set("ink", "accent") }
            case 21: screen.repaint(dark: true)
            case 26: screen.change(0.2) { $0.set("items", self.items(400, dropped: 40)) }
            case 32: screen.change(0) { $0.set("wide", .bool(true)) }
            case 37: screen.change(0.2) { $0.set("wide", .bool(false)) }
            default: break
            }
            return true
        }))
        return (picture, screen.painter.replayed)
    }

    func testAMovedBandLooksLikePaintedRows() throws {
        var replayed = 0
        let steps = [1, 2, 3, 4, 5, 6, 7, 10, 11, 12, 13, 17, 18, 22, 23, 27, 28, 30, 33, 34, 38, 40, 44]
        for (scale, steps, pointer) in [(Float(1), steps, false), (1, [12, 13, 14, 16, 26, 27], true), (2, [7, 28], false), (1.5, [7, 28], false)] {
            for steps in steps {
                let copied = try grid(steps: steps, scale: scale, reuses: true, pointer: pointer), painted = try grid(steps: steps, scale: scale, reuses: false, pointer: pointer)
                XCTAssertEqual(copied.picture, painted.picture, "scale \(scale), \(steps) steps, pointer \(pointer)")
                XCTAssertEqual(painted.replayed, 0)
                replayed += copied.replayed
            }
        }
        XCTAssertGreaterThan(replayed, 500)
    }

    private struct Pixels {
        let ids: [UInt32]

        init(_ shades: Int...) {
            ids = shades.map { shade in
                let id = loom_image_create()
                Pixels.fill(id, shade)
                return id
            }
        }

        static func fill(_ id: UInt32, _ shade: Int) {
            let pixels = [[UInt8]](repeating: [UInt8(shade), 90, 40, 255], count: 64).flatMap { $0 }
            XCTAssertTrue(loom_image_show(id, 8, 8, pixels, pixels.count))
        }
    }

    private func film(_ source: String, _ steps: Int, scale: Float = 1, reuses: Bool, prepare: (Screen) -> Void = { _ in }, _ act: @escaping (Int, Screen) -> Void) throws -> (picture: Data, replayed: Int) {
        let size = CGSize(width: 240, height: 260), screen = try Screen(document: LoomCompiler.compile(source), title: "", size: size, state: ["items": items(200)])
        var time = 0.0
        screen.painter.reusesRows = reuses
        screen.painter.reusesChildren = false
        screen.clock.uptime = { time }
        prepare(screen)
        let picture = try picture(Film(size: size, scale: scale, frame: { screen.frame(size, scale: $0, time: time) }, step: { step in
            guard step < steps else { return false }
            time = Double(step + 1) / 60
            act(step, screen)
            return true
        }))
        return (picture, screen.painter.replayed)
    }

    private func compare(_ source: String, _ steps: [Int], changesAt change: Int, scale: Float = 1, prepare: (Screen) -> Void = { _ in }, _ move: @escaping (Int, Screen) -> Void, change act: @escaping (Int, Screen) -> Void, file: StaticString = #filePath, line: UInt = #line) throws {
        func shot(_ count: Int, reuses: Bool, changes: Bool = true) throws -> (picture: Data, replayed: Int) {
            try film(source, count, scale: scale, reuses: reuses, prepare: prepare) { step, screen in
                move(step, screen)
                if changes { act(step, screen) }
            }
        }
        for count in steps {
            let copied = try shot(count, reuses: true)
            XCTAssertEqual(copied.picture, try shot(count, reuses: false).picture, "\(count) steps of \(source)", file: file, line: line)
            XCTAssertGreaterThan(copied.replayed, 0, "\(count) steps of \(source)", file: file, line: line)
        }
        XCTAssertNotEqual(try shot(change, reuses: false).picture, try shot(change, reuses: false, changes: false).picture, "step \(change) shows no change in \(source)", file: file, line: line)
    }

    private func tiles(_ tile: String, around change: String = ".fillHeight()", above: String = "0", second: String = "", columns: Int = 4, state: String = "") -> String {
        """
        state items = []
        \(state)
        ZStack(alignment: .topLeading) {
            ScrollView {
                VStack(spacing: 0) {
                    Rect().frame(width: 9, height: \(above))
                    LazyGrid(columns: \(columns), spacing: 2) {
                        for it in items key it.id {
                            if it.header { HStack { Text(it.title).font(size: 12) }.section().sticky() } else { ZStack { \(tile) }.frame(width: "100%").aspect(1) \(second) }
                        }
                    }
                }
            }.fillWidth()\(change)
        }.background(.background)
        """
    }

    private func scroll(_ screen: Screen, _ dy: Double) { screen.scroll(CGPoint(x: 100, y: 100), dx: 0, dy: dy, precise: true) }

    func testAPictureThatChangesIsShownInABand() throws {
        for name in ["Image(\"tile\").contentMode(\"fill\").fillWidth().fillHeight()", "Rect().fill(\"accent\").fillWidth().fillHeight() Image(\"other\").contentMode(\"fill\").frame(width: 20, height: 20) Image(\"tile\").contentMode(\"fill\").frame(width: 9, height: 9)"] {
            for change in 0..<4 {
                var made: Pixels?, current: Int? = 0
                try compare(tiles(name), [4, 5, 6, 7], changesAt: 5, prepare: { screen in
                    (made, current) = (nil, change == 2 ? nil : 0)
                    screen.images.host = { name, _ in
                        if made == nil { made = Pixels(0, 200, 90) }
                        return name == "tile" ? current.map { HostPicture(id: made!.ids[$0]) } : name == "other" ? HostPicture(id: made!.ids[2]) : nil
                    }
                }, { step, screen in self.scroll(screen, step == 3 ? -70 : -6) }, change: { step, _ in
                    guard step == 4 else { return }
                    switch change {
                    case 0, 2: current = 1
                    case 1: Pixels.fill(made!.ids[0], 250)
                    default: current = nil
                    }
                    LoomDesktop.loom_host_redraw()
                })
            }
        }
    }

    func testAnEmojiThatArrivesIsShownInABand() throws {
        var made: Pixels?, current: Int?
        for first in [nil, 0] {
            try compare(tiles("Text { Span(\"W\").emoji(\"smile\") }.font(size: 20)"), [4, 5, 6, 7], changesAt: 5, prepare: { screen in
                (made, current) = (nil, first)
                screen.painter.mountEmoji = { items, _, _, _ in
                    if made == nil { made = Pixels(0, 200) }
                    return { items.map { item in current.map { InlineEmoji.Picture(id: made!.ids[$0], frame: item.rect) } } }
                }
            }, { step, screen in self.scroll(screen, step == 3 ? -70 : -6) }, change: { step, _ in
                guard step == 4 else { return }
                current = 1
                LoomDesktop.loom_host_redraw()
            })
        }
    }

    func testAPictureThatPlaysIsShownInEveryFrame() throws {
        var made: Pixels?, turn = 0
        try compare(tiles("Image(\"tile\").contentMode(\"fill\").fillWidth().fillHeight()"), [3, 4, 5, 6], changesAt: 5, prepare: { screen in
            (made, turn) = (nil, 0)
            screen.images.host = { name, _ in
                if made == nil { made = Pixels(0, 60, 120, 180, 240, 90, 30) }
                return name == "tile" ? HostPicture(id: made!.ids[turn], next: 1.0 / 60) : nil
            }
        }, { step, screen in self.scroll(screen, step < 2 ? -8 : -1) }, change: { step, _ in turn = step + 1 })
    }

    func testAPictureThatStartsToPlayIsShownInEveryFrame() throws {
        var made: Pixels?, turn = 0
        try compare(tiles("Image(\"tile\").contentMode(\"fill\").fillWidth().fillHeight()"), [4, 6, 7, 8], changesAt: 7, prepare: { screen in
            (made, turn) = (nil, 0)
            screen.images.host = { name, _ in
                if made == nil { made = Pixels(0, 60, 120, 180, 240, 90, 30, 200, 10, 70) }
                return name == "tile" ? HostPicture(id: made!.ids[turn < 5 ? 0 : turn], next: turn < 4 ? nil : 1.0 / 60) : nil
            }
        }, { step, screen in self.scroll(screen, step < 2 ? -8 : -1) }, change: { step, _ in
            turn = step
            if step == 4 { LoomDesktop.loom_host_redraw() }
        })
    }

    func testAListWhoseSurroundingsChangeIsPaintedAgain() throws {
        for change in [".frame(height: on ? 130 : 260)"] + [".opacity(on ? 0.5 : 1)", ".cornerRadius(on ? 60 : 0).clip()", ".scale(on ? 0.9 : 1)", ".blend(on ? \"multiply\" : \"normal\")", ".color(on ? \"red\" : \"text\")", ".rotation(on ? 20 : 0)", ".offset(x: 0, y: on ? 0.4 : 0)", ".blur(on ? 4 : 0)", ".mask(on ? \"circle\" : \"\")", ".transform(matrix: on ? [1, 0, 0.3, 1, 0, 0] : [1, 0, 0, 1, 0, 0])"].map({ ".fillHeight()" + $0 }) {
            try compare(tiles("Rect().fill(it.color).fillWidth().fillHeight() Text(it.title).font(size: 10)", around: change, state: "state on = false"), [4, 5, 6, 8, 9, 11], changesAt: 5, { step, screen in
                if step < 3 { self.scroll(screen, -25) }
                if step == 6 { self.scroll(screen, -33) }
            }, change: { step, screen in
                if step == 4 || step == 8 { screen.change(0) { $0.set("on", .bool(step == 4)) } }
            })
        }
    }

    func testAListThatMovesByAPartOfAPixelIsPaintedAgain() throws {
        for (above, scale) in [("on ? 11.3 : 10", Float(1.5)), ("on ? 13.25 : 10", 2)] {
            try compare(tiles("Rect().fill(it.color).fillWidth().fillHeight() Circle().fill(\"red\").frame(width: 9, height: 9)", above: above, state: "state on = false"), [4, 5, 6, 8], changesAt: 5, scale: scale, { step, screen in
                if step < 4 { self.scroll(screen, step % 2 == 0 ? -4 : 4) }
            }, change: { step, screen in
                if step == 4 { screen.change(0) { $0.set("on", .bool(true)) } }
            })
        }
    }

    func testAWindowThatGrowsShowsItsRowsWhole() throws {
        try compare(tiles("Rect().fill(it.color).fillWidth().fillHeight() Text(it.title).font(size: 10)", around: ".frame(height: on ? 260 : 131)", state: "state on = false"), [9, 10, 11, 12], changesAt: 10, { step, screen in
            if step < 9 { self.scroll(screen, -3) }
        }, change: { step, screen in
            if step == 9 { screen.change(0) { $0.set("on", .bool(true)) } }
        })
    }

    func testRowsAreWholeWhenTheyComeIntoTheWindow() throws {
        let deep = "VStack(spacing: 80) { Rect().fill(\"red\").frame(width: 30, height: 9) Circle().fill(it.color).frame(width: 12, height: 12) }"
        let round = "ZStack { Rect().fill(it.color).fillWidth().fillHeight() Text(it.title) }.fillWidth().fillHeight().cornerRadius(16).clip()"
        let faded = "ZStack { Rect().fill(it.color).fillWidth().fillHeight() Rect().fill(\"red\").frame(width: 30, height: 30) }.opacity(0.5)"
        let masked = "ZStack { ZStack { Rect().fill(it.color).fillWidth().fillHeight() Text(it.title) }.fillWidth().fillHeight().mask(\"circle\") }.fillWidth().fillHeight().clip()"
        for (tile, columns) in [(deep, 2), (round, 2), (faded, 4), (masked, 4)] {
            try compare(tiles(tile, columns: columns), Array(3...24), changesAt: 20, { step, screen in self.scroll(screen, -4) }, change: { step, screen in self.scroll(screen, step < 12 ? -4 : 2) })
        }
    }

    private func pile(_ motion: String = "") -> String {
        """
        state items = []
        state picked = -1
        ScrollView {
            ZStack(alignment: .topLeading) {
                for it in items key it.id {
                    ZStack { Rect().fill(it.color).fillWidth().fillHeight() Text(it.title).font(size: 10) }.frame(width: 40, height: 40).zIndex(it.id == picked ? 1 : 0).margin(top: it.id * 53 % 607, leading: it.id * 29 % 199)\(motion)
                }
            }
        }.background(.background)
        """
    }

    func testRowsThatLeaveAPileAreShownUntilTheyAreGone() throws {
        for motion in [".transition(.fade)", ".transition(.scale)"] {
            try compare(pile(motion), [4, 5, 6, 7, 9, 12, 20], changesAt: 7, { step, screen in
                if step < 3 { self.scroll(screen, -9) }
            }, change: { step, screen in
                if step == 4 { screen.change(0.15) { $0.set("items", self.items(200, dropped: 12)) } }
            })
        }
    }

    func testRowsThatOverlapKeepTheirOrder() throws {
        try compare(pile(), [3, 5, 6, 8, 11, 14], changesAt: 5, { step, screen in self.scroll(screen, step < 8 ? -9 : 14) }, change: { step, screen in
            if step == 4 { screen.change(0) { $0.set("picked", .int(12)) } }
        })
    }

    func testAPictureIsAskedForWhenItsRowIsInTheWindow() throws {
        var made: Pixels?, asked: Set<String> = []
        for columns in [2, 4] {
            try compare(tiles("ZStack { Image(it.title).contentMode(\"fill\").fillWidth().fillHeight() }.fillWidth().fillHeight().clip()", columns: columns), Array(3...16), changesAt: 12, prepare: { screen in
                (made, asked) = (nil, [])
                screen.images.host = { name, _ in
                    if made == nil { made = Pixels(0) }
                    if asked.insert(name).inserted { return nil }
                    return HostPicture(id: made!.ids[0])
                }
            }, { step, screen in self.scroll(screen, -7) }, change: { step, screen in
                self.scroll(screen, -4)
                LoomDesktop.loom_host_redraw()
            })
        }
    }

    func testAPictureThatIsAwaitedLeavesItsPlaceEmpty() throws {
        for first in [true, false] {
            var isAwaited = first
            try compare(tiles("Image(\"play.fill\").frame(width: 30, height: 30)"), [4, 5, 6, 7], changesAt: 5, prepare: { screen in
                isAwaited = first
                screen.images.host = { _, _ in nil }
                screen.images.hostHandles = { _ in isAwaited }
            }, { step, screen in self.scroll(screen, -6) }, change: { step, _ in
                guard step == 4 else { return }
                isAwaited = !first
                LoomDesktop.loom_host_redraw()
            })
        }
    }

    func testARowThatLeavesAConditionInAnItemIsShownUntilItIsGone() throws {
        let row = "ZStack { Rect().fill(it.color).fillWidth().fillHeight() }.frame(width: \"100%\").aspect(1)"
        let source = tiles("").replacingOccurrences(of: "else { ZStack {  }.frame(width: \"100%\").aspect(1)  }", with: "else { if it.kind > 0 { if it.id == picked { \(row).transition(.fade) } else { \(row.replacingOccurrences(of: "it.color", with: "\"text\"")) } } }")
            .replacingOccurrences(of: "state items = []", with: "state items = []\nstate picked = 2")
        try compare(source, [3, 5, 6, 7, 8, 10, 14, 20], changesAt: 7, { step, screen in
            if step < 3 { self.scroll(screen, -4) }
        }, change: { step, screen in
            if step == 4 { screen.change(0.1) { $0.set("picked", .int(0)) } }
        })
    }

    func testRowsThatRestBetweenTwoMotionsArePaintedWhenTheyMove() throws {
        let tile = "Rect().fill(it.color).fillWidth().fillHeight().keyframes(opacity: [1, 1, 1, 0.2, 1], duration: 0.4, repeat: true)"
        for steps in [6, 14, 17, 20, 23, 30] {
            func shot(_ reuses: Bool) throws -> Data {
                try film(tiles(tile), steps, reuses: reuses) { step, screen in
                    if step < 3 { self.scroll(screen, -4) }
                }.picture
            }
            XCTAssertEqual(try shot(true), try shot(false), "\(steps) steps")
        }
    }

    func testAnItemOfTwoRowsIsPaintedWhole() throws {
        let row = "ZStack { Rect().fill(it.id == picked ? \"red\" : it.color).fillWidth().fillHeight() Text(it.title).font(size: 10) }.frame(width: \"100%\").aspect(1)"
        for second in [row, "if it.id == picked { \(row) }", "if it.id != picked { \(row).transition(.fade) }"] {
            try compare(tiles("Rect().fill(it.color).fillWidth().fillHeight()", second: second, state: "state picked = 0"), [3, 5, 6, 8, 12], changesAt: 8, { step, screen in
                if step < 3 { self.scroll(screen, -4) }
            }, change: { step, screen in
                if step == 4 { screen.change(0.1) { $0.set("picked", .int(3)) } }
            })
        }
    }

    func testRowsThatComeAndGoAreShownAmongTheOthers() throws {
        for motion in [".transition(.fade)", ".transition(.scale)", ""] {
            try compare(tiles("Rect().fill(it.color).fillWidth().fillHeight()").replacingOccurrences(of: ".aspect(1)", with: ".aspect(1)" + motion), [3, 5, 6, 8, 13, 15, 16, 18, 24], changesAt: 6, { step, screen in
                if step < 3 || step == 15 { self.scroll(screen, -4) }
            }, change: { step, screen in
                if step == 4 { screen.change(0.1) { $0.set("items", self.items(200, dropped: 5)) } }
                if step == 13 { screen.change(0.1) { $0.set("items", self.items(200, dropped: 8)) } }
            })
        }
    }

    func testRowsThatHoldOtherListsOrStandInFrontArePaintedInOrder() throws {
        let nested = "VStack(spacing: 1) { for n in [1, 2, 3] key n { HStack { Rect().fill(n == picked ? \"red\" : \"accent\").frame(width: 30, height: 9) } } }"
        let raised = "Rect().fill(it.color).fillWidth().fillHeight().zIndex(it.id == picked ? 1 : 0).scale(it.id == picked ? 1.6 : 1)"
        let hidden = "Rect().fill(it.color).fillWidth().fillHeight().hidden(it.id == picked)"
        for tile in [nested, raised, hidden] {
            try compare(tiles(tile, state: "state picked = 0"), [3, 5, 6, 9, 10], changesAt: 5, { step, screen in
                if step < 2 { self.scroll(screen, -9) }
            }, change: { step, screen in
                if step == 4 { screen.change(0) { $0.set("picked", .int(2)) } }
                if step == 8 { screen.change(0) { $0.set("picked", .int(7)) } }
            })
        }
    }

    func testARedrawThatTheHostAsksForIsNewsAlsoDuringAScroll() throws {
        let screen = try Screen(document: LoomCompiler.compile("Text(\"a\")"), title: "", size: CGSize(width: 40, height: 40), state: [:])
        func news(_ act: () -> Void) -> Int {
            let before = RenderWindows.news
            RenderWindows.quietly(true, act)
            return RenderWindows.news - before
        }
        screen.emitted = { _, _ in
            LoomDesktop.loom_host_redraw()
            return true
        }
        XCTAssertEqual(news { LoomDesktop.loom_host_redraw() }, 0)
        XCTAssertEqual(news { screen.loomRuntimeNeedsFlush(screen.runtime) }, 0)
        XCTAssertEqual(news { screen.loomRuntime(screen.runtime, emitted: "scrolled", args: []) }, 1)
        screen.needsFlush = { LoomDesktop.loom_host_redraw() }
        XCTAssertEqual(news { screen.loomRuntimeNeedsFlush(screen.runtime) }, 1)
        let before = RenderWindows.news
        LoomDesktop.loom_host_redraw_window(0)
        XCTAssertEqual(RenderWindows.news, before + 1)
    }

    func testAWheelFindsTheRowUnderThePointer() throws {
        let source = tiles("Rect().fill(it.color).fillWidth().fillHeight()")
        let size = CGSize(width: 240, height: 260), screen = try Screen(document: LoomCompiler.compile(source), title: "", size: size, state: ["items": items(200)])
        var time = 0.0
        screen.clock.uptime = { time }
        _ = try picture(Film(size: size, scale: 1, frame: { screen.frame(size, scale: $0, time: time) }, step: { step in
            guard step < 30 else { return false }
            time = Double(step + 1) / 60
            self.scroll(screen, step % 5 == 4 ? 40 : -37)
            if step % 7 == 3 { screen.change(0) { $0.set("items", self.items(200, dropped: step + 20)) } }
            for y in stride(from: 22.0, to: 260, by: 19) {
                for x in [5.0, 65, 118, 121, 190, 239] {
                    let p = CGPoint(x: x, y: y), found = screen.hit(p) { $0.kind == .rect }?.element
                    var expected: Element?
                    func search(_ e: Element) {
                        if e.kind == .rect, Painter.window(e).bounds(CGRect(origin: .zero, size: e.frame.size)).contains(p) { expected = e }
                        e.children.forEach(search)
                    }
                    search(screen.runtime.root)
                    XCTAssertTrue(found === expected, "step \(step) at \(x), \(y)")
                }
            }
            return true
        }))
    }
}
