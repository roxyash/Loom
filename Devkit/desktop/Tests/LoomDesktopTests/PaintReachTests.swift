@testable import LoomDesktop
import LoomCompiler
import LoomCore
import XCTest

final class PaintReachTests: XCTestCase {
    private let size = CGSize(width: 200, height: 200)

    private func open(_ source: String, state: [String: Value] = [:]) throws -> Screen {
        let screen = try Screen(document: LoomCompiler.compile(source), title: "", size: size, state: state)
        screen.emitted = { _, _ in true }
        for time in [0, 0.01] { screen.frame(size, scale: 1, time: time) }
        return screen
    }

    private func element(_ screen: Screen, _ id: String) throws -> Element {
        var found: Element?
        screen.runtime.root.forEachDescendant { if $0.style.id == id { found = $0 } }
        return try XCTUnwrap(found)
    }

    private func drawn(_ screen: Screen, _ id: String) throws -> DrawnReach {
        let e = try element(screen, id)
        return screen.painter.drawn(e, screen.painter.look(e))
    }

    private func area(_ screen: Screen, _ id: String) throws -> Area {
        let e = try element(screen, id)
        return screen.painter.reach(of: e, screen.painter.look(e))
    }

    private func rows(_ row: String) -> String {
        """
        ScrollView { VStack(spacing: 0) { for i in range(20) key i { \(row) } } }.frame(width: 200, height: 200)
        """
    }

    func testRowsOutsideTheViewAreSkippedWhole() throws {
        let row = "HStack { VStack { Text(\"a\"); Text(\"b\") } }.frame(width: 200, height: 100)"
        let screen = try open(rows(row))
        XCTAssertGreaterThanOrEqual(screen.painter.outOfSight, 16)
        screen.scroll(CGPoint(x: 50, y: 50), dx: 0, dy: -900, precise: true)
        screen.frame(size, scale: 1, time: 0.1)
        XCTAssertGreaterThanOrEqual(screen.painter.outOfSight, 14)
    }

    func testAnAnimatedRowIsSkippedOnlyWhileItRests() throws {
        let row = "HStack { VStack { Text(\"a\") }.opacity(dim ? 0.5 : 1).animation(duration: 1) }.frame(width: 200, height: 100)"
        let screen = try open("state dim = false\n" + rows(row))
        func skipped(at time: Double) -> Int {
            screen.frame(size, scale: 1, time: time)
            return screen.painter.outOfSight
        }
        XCTAssertGreaterThanOrEqual(skipped(at: 0.1), 16)
        screen.change(0) { $0.set("dim", .bool(true)) }
        XCTAssertEqual(skipped(at: 0.2), 0)
        XCTAssertEqual(skipped(at: 0.7), 0)
        _ = skipped(at: 2)
        XCTAssertGreaterThanOrEqual(skipped(at: 2.1), 16)
    }

    func testAnAnimatedUpdateElsewhereKeepsRowsOutOfSight() throws {
        let row = "HStack { VStack { Rect().frame(width: i == 1 && wide ? 80 : 20, height: 20) } }.frame(width: 200, height: 100)"
        let screen = try open("state wide = false\n" + rows(row))
        screen.change(1) { $0.set("wide", .bool(true)) }
        for time in [0.1, 0.4, 0.8] {
            screen.frame(size, scale: 1, time: time)
            XCTAssertGreaterThanOrEqual(screen.painter.outOfSight, 16)
        }
    }

    func testAnAnimatedUpdateOutOfSightIsUnderWayWhenItsRowScrollsIn() throws {
        let row = "HStack { VStack { Rect().frame(width: 20, height: 20).opacity(i == 9 && dim ? 0 : 1).id(\"r\\(i)\") } }.frame(width: 200, height: 100)"
        let screen = try open("state dim = false\n" + rows(row))
        screen.frame(size, scale: 1, time: 0.05)
        screen.change(1) { $0.set("dim", .bool(true)) }
        screen.frame(size, scale: 1, time: 0.1)
        screen.frame(size, scale: 1, time: 0.3)
        screen.scroll(CGPoint(x: 50, y: 50), dx: 0, dy: -900, precise: true)
        screen.frame(size, scale: 1, time: 0.6)
        let opacity = try XCTUnwrap(screen.painter.animated(element(screen, "r9"))).opacity
        XCTAssertTrue(opacity > 0.05 && opacity < 0.95, "\(opacity)")
    }

    func testAPlayedKeyframeDoesNotPlayAgainWhenItsRowScrollsBack() throws {
        let row = "HStack { VStack { Text(\"a\").id(\"t\\(i)\").keyframes(scale: [1, 2, 1], duration: 0.4) } }.frame(width: 200, height: 100)"
        let screen = try open(rows(row)), point = CGPoint(x: 50, y: 50)
        for time in [0.2, 0.5, 0.6] { screen.frame(size, scale: 1, time: time) }
        XCTAssertGreaterThan(screen.painter.outOfSight, 0)
        for (step, time) in [(-900.0, 0.8), (900.0, 1.0)] {
            screen.scroll(point, dx: 0, dy: step, precise: true)
            for later in [0, 0.05, 0.1] {
                screen.frame(size, scale: 1, time: time + later)
                for i in 0..<20 { XCTAssertNil(screen.painter.animated(try element(screen, "t\(i)"))) }
            }
        }
    }

    func testAChildDrawnOutsideItsRowKeepsTheRowInSight() throws {
        let screen = try open("""
        ZStack(alignment: .topLeading) {
            HStack { VStack { Rect().fill(.red).frame(width: 20, height: 20).offset(y: -350).id("far") } }.frame(width: 100, height: 40).margin(top: 400).id("row")
        }
        """)
        XCTAssertEqual(screen.painter.outOfSight, 0)
        XCTAssertLessThan(try area(screen, "row").top, -300)
    }

    func testAViewThatRepeatsItsContentKeepsItsRowInSight() throws {
        let screen = try open("""
        ZStack(alignment: .topLeading) {
            HStack { VStack { VStack { Rect().fill(.red).frame(width: 20, height: 20) }.id("copies").replicate(count: 3, y: -200) } }.frame(width: 100, height: 40).margin(top: 400)
        }
        """)
        XCTAssertEqual(screen.painter.outOfSight, 0)
        XCTAssertFalse(try drawn(screen, "copies").isStill)
    }

    func testTheReachFollowsAChange() throws {
        let screen = try open("""
        state wide = false
        ZStack(alignment: .topLeading) { HStack { VStack { Rect().frame(width: 20, height: 20).offset(x: wide ? 150 : 0) } }.frame(width: 40, height: 40).id("row") }
        """)
        XCTAssertLessThan(try area(screen, "row").right, 60)
        screen.change(0) { $0.set("wide", .bool(true)) }
        screen.frame(size, scale: 1, time: 0.1)
        XCTAssertGreaterThan(try area(screen, "row").right, 150)
        XCTAssertEqual(screen.hit(CGPoint(x: 165, y: 15)) { $0.kind == .rect }?.element.kind, .rect)
    }

    func testShadowsAndBlursInsideWidenWhatAViewDraws() throws {
        let screen = try open("""
        VStack(spacing: 0) {
            VStack { HStack { Rect().frame(width: 20, height: 20) }.shadow(color: .black, radius: 30, y: 10, opacity: 0.5) }.id("shadow")
            VStack { HStack { Rect().frame(width: 20, height: 20) }.blur(20) }.id("blur")
        }
        """)
        XCTAssertGreaterThanOrEqual(try drawn(screen, "shadow").spill, 100)
        XCTAssertGreaterThanOrEqual(try drawn(screen, "blur").spill, 60)
    }

    func testAnUnclippedShadowedViewWithAnAnimationInsideIsNotStill() throws {
        let inner = "VStack { Rect().opacity(on ? 1 : 0).animation(duration: 1).frame(width: 20, height: 20) }"
        let screen = try open("""
        state on = true
        VStack(spacing: 0) { VStack { \(inner).clip().shadow(4) }.id("shadowed"); VStack { \(inner).clip() }.id("clipped") }
        """)
        XCTAssertFalse(try drawn(screen, "shadowed").isStill)
        XCTAssertTrue(try drawn(screen, "clipped").isStill)
    }

    func testAnAnimationStartedOutOfSightIsUnderWayWhenItsRowScrollsIn() throws {
        let screen = try open("""
        state dim = false
        ScrollView { VStack(spacing: 0) {
            Rect().frame(width: 200, height: 1000)
            HStack { VStack { Rect().frame(width: 20, height: 20) }.opacity(dim ? 0 : 1).animation(duration: 1, curve: "linear").id("fading") }.frame(width: 200, height: 100)
        } }.frame(width: 200, height: 200)
        """)
        screen.change(0) { $0.set("dim", .bool(true)) }
        screen.frame(size, scale: 1, time: 0.1)
        screen.scroll(CGPoint(x: 50, y: 50), dx: 0, dy: -900, precise: true)
        screen.frame(size, scale: 1, time: 0.6)
        let shown = try XCTUnwrap(screen.painter.animated(element(screen, "fading")))
        XCTAssertEqual(shown.opacity, 0.5, accuracy: 0.05)
    }
}
