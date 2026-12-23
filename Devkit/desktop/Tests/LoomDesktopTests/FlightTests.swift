@testable import LoomDesktop
import LoomCompiler
import LoomCore
import XCTest

final class FlightTests: XCTestCase {
    private let size = CGSize(width: 300, height: 300)

    private func open(_ modifiers: String) throws -> (screen: Screen, tile: Element) {
        let source = """
        state on = false
        VStack { ZStack { Text("a") }.frame(width: on ? 200 : 60, height: on ? 90 : 40)\(modifiers).id("tile") }.padding(20)
        """
        let screen = try Screen(document: LoomCompiler.compile(source), title: "", size: size, state: [:])
        screen.frame(size, scale: 1, time: 0)
        var tile: Element?
        screen.runtime.root.forEachDescendant { if $0.style.id == "tile" { tile = $0 } }
        return (screen, try XCTUnwrap(tile))
    }

    private func flight(_ painter: Painter, _ tile: Element) -> Moving? {
        guard case let .flying(shown)? = painter.animations.course(tile, painter.rest(tile)) else { return nil }
        return shown
    }

    private func check(_ a: Moving, _ b: Shown, _ message: String) {
        XCTAssertEqual(a.frame, b.frame, message)
        XCTAssertEqual(a.padding, b.padding, message)
        XCTAssertEqual(a.opacity, b.opacity, message)
        XCTAssertEqual(a.turn, b.turn, message)
        XCTAssertEqual(a.radii, b.radii, message)
        XCTAssertEqual(a.fill.ink?.packed, b.fill.ink?.packed, message)
        XCTAssertEqual(a.border, b.border, message)
        XCTAssertEqual(a.edge.ink?.packed, b.edge.ink?.packed, message)
        XCTAssertEqual(a.blur, b.blur, message)
    }

    func testAViewInFlightMovesAsIfItsLookWasReadEveryFrame() throws {
        for modifiers in ["", ".cornerRadius(on ? 20 : 4)", ".opacity(on ? 0.3 : 1)", ".background(on ? .accent : .surface)", ".rotation(on ? 90 : 0).scale(on ? 1.5 : 1)", ".border(.accent, on ? 4 : 1)", ".blur(on ? 6 : 0)", ".offset(x: on ? 30 : 0, y: 4)"] {
            for curve in ["0.4", ".snappy"] {
                let (screen, tile) = try open(modifiers + ".animation(\(curve))"), painter = screen.painter
                XCTAssertNil(flight(painter, tile))
                screen.runtime.set("on", .bool(true))
                screen.frame(size, scale: 1, time: 1)
                var flown = 0
                for step in 1...90 {
                    if step == 7 { screen.runtime.set("on", .bool(false)) }
                    screen.frame(size, scale: 1, time: 1 + Double(step) / 60)
                    if let flying = flight(painter, tile) {
                        flown += 1
                        check(flying, painter.shown(tile).look, "\(modifiers) \(curve) at \(step)")
                    }
                }
                XCTAssertGreaterThan(flown, 8, "\(modifiers) \(curve)")
                XCTAssertNil(flight(painter, tile))
            }
        }
    }

    func testViewsMovedByAnUpdateFlyToo() throws {
        let source = "state on = false\nVStack { ZStack { Text(\"a\").background(on ? .accent : .surface).cornerRadius(on ? 9 : 2) }.frame(width: on ? 200 : 60, height: 40).id(\"tile\") }.padding(20)"
        let screen = try Screen(document: LoomCompiler.compile(source), title: "", size: size, state: [:]), painter = screen.painter
        screen.frame(size, scale: 1, time: 0)
        screen.change(0.3) { $0.set("on", .bool(true)) }
        var flown = 0
        for step in 0...30 {
            screen.frame(size, scale: 1, time: 1 + Double(step) / 60)
            screen.runtime.root.forEachDescendant { e in
                guard painter.animations.covers(e), let flying = flight(painter, e) else { return }
                flown += 1
                check(flying, painter.shown(e).look, "\(e.kind) at \(step)")
            }
        }
        XCTAssertGreaterThan(flown, 20)
    }

    func testAPhotoInFlightIsAskedForAtItsRestingSize() throws {
        let source = "state on = false\nVStack { Image(\"p\").contentMode(\"fill\").padding(4).frame(width: on ? 200 : 60, height: on ? 200 : 60) }"
        let screen = try Screen(document: LoomCompiler.compile(source), title: "", size: size, state: [:])
        var sizes: [CGSize] = []
        screen.images.host = { _, size in
            if sizes.last != size { sizes.append(size) }
            return HostPicture(id: 0)
        }
        screen.frame(size, scale: 1, time: 0)
        screen.change(0.3) { $0.set("on", .bool(true)) }
        for step in 0...30 { screen.frame(size, scale: 1, time: 1 + Double(step) / 60) }
        XCTAssertEqual(sizes, [CGSize(width: 52, height: 52), CGSize(width: 192, height: 192)])
    }

    func testAChangedLookEndsTheFlight() throws {
        let (screen, tile) = try open(".cornerRadius(on ? 20 : 4).animation(0.4)"), painter = screen.painter
        screen.runtime.set("on", .bool(true))
        for step in 0...3 { screen.frame(size, scale: 1, time: 1 + Double(step) / 60) }
        XCTAssertNotNil(flight(painter, tile))
        tile.invalidateLayout()
        screen.runtime.set("on", .bool(false))
        _ = screen.runtime.flush()
        XCTAssertNil(flight(painter, tile))
    }

    func testKeyframesAreReadEveryFrame() throws {
        let (screen, tile) = try open(".animation(0.4).keyframes(rotation: [0, 90], duration: 1)"), painter = screen.painter
        screen.runtime.set("on", .bool(true))
        for step in 0...3 { screen.frame(size, scale: 1, time: 1 + Double(step) / 60) }
        XCTAssertNil(flight(painter, tile))
    }
}
