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
                    if it.header { Text(it.title).font(size: 12, weight: "semibold").padding(h: 8, v: 5).fillWidth().background(.background, opacity: 0.9).section().sticky() }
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
        for scale in [Float(1), 2, 1.5] {
            for steps in 1...44 where scale == 1 || steps % 5 == 0 {
                for pointer in [false, true] where !pointer || steps > 11 {
                    let copied = try grid(steps: steps, scale: scale, reuses: true, pointer: pointer), painted = try grid(steps: steps, scale: scale, reuses: false, pointer: pointer)
                    XCTAssertEqual(copied.picture, painted.picture, "scale \(scale), \(steps) steps, pointer \(pointer)")
                    replayed += copied.replayed
                }
            }
        }
        XCTAssertGreaterThan(replayed, 1000)
    }

    func testAPictureThatChangesIsShownInABand() throws {
        func shown(_ reuses: Bool) throws -> Data {
            let size = CGSize(width: 240, height: 260), pictures = (0..<2).map { shade in
                let id = loom_image_create()
                let pixels = (0..<64).flatMap { _ in [UInt8(shade * 200), 90, 40, 255] }
                _ = loom_image_show(id, 8, 8, pixels, pixels.count)
                return id
            }
            defer { pictures.forEach(loom_image_close) }
            let screen = try Screen(document: LoomCompiler.compile(source.replacingOccurrences(of: "Rect().fill(it.color)", with: "Image(\"tile\")")), title: "", size: size, state: ["items": items(200)])
            var time = 0.0, current = 0
            screen.painter.reusesRows = reuses
            screen.clock.uptime = { time }
            screen.images.host = { name, _ in name == "tile" ? HostPicture(id: pictures[current]) : nil }
            return try picture(Film(size: size, scale: 1, frame: { screen.frame(size, scale: $0, time: time) }, step: { step in
                guard step < 6 else { return false }
                time = Double(step + 1) / 60
                screen.scroll(CGPoint(x: 100, y: 100), dx: 0, dy: -20, precise: true)
                if step == 5 {
                    current = 1
                    LoomDesktop.loom_host_redraw()
                }
                return true
            }))
        }
        XCTAssertEqual(try shown(true), try shown(false))
    }
}
