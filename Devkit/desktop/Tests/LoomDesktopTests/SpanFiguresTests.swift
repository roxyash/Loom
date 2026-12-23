@testable import LoomDesktop
import LoomCore
import XCTest

final class SpanFiguresTests: XCTestCase {
    func testBackgroundShapesAreMadeOnceForABlockAWidthAndAnAlignment() throws {
        prepareDesktopText()
        let type = try Typesetter(palette: Palette(file: nil, name: "light"), images: Images(icons: nil, media: nil))
        let face = Face(family: Palette.system, size: 14, weight: 400), figures = SpanFigures()
        let block = type.line("a", face, Ink(0, 0, 0)), other = type.line("b", face, Ink(0, 0, 0))
        var made = 0
        func ask(_ block: TextBlock, _ width: Double, _ align: Align) { _ = figures.figures(block, width: width, align: align) { made += 1; return [] } }
        for _ in 0..<3 { ask(block, 100, .start) }
        XCTAssertEqual(made, 1)
        ask(other, 100, .start)
        ask(other, 120, .start)
        ask(other, 120, .center)
        XCTAssertEqual(made, 4)
    }

    func testAPlacedTextKeepsItsBackgroundShapes() throws {
        prepareDesktopText()
        let type = try Typesetter(palette: Palette(file: nil, name: "light"), images: Images(icons: nil, media: nil))
        let placed = type.richPlaced(.list([.record(["text": "a "]), .record(["text": "marked", "background": "accent"])]), ink: Ink(0, 0, 0), width: 200, lines: 0)
        let shapes = placed.backgrounds
        XCTAssertEqual(shapes.count, 1)
        let kept = placed.content.figures?.figures(placed.block, width: placed.width, align: placed.align) { [] }
        XCTAssertEqual(kept?.count, 1)
    }
}
