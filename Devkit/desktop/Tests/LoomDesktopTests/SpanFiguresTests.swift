@testable import LoomDesktop
import LoomCore
import XCTest

final class SpanFiguresTests: XCTestCase {
    private func placed(_ color: String, on type: Typesetter) -> Typesetter.Placed {
        type.richPlaced(.list([.record(["text": "a "]), .record(["text": "marked", "background": .string(color)])]), ink: Ink(0, 0, 0), width: 200, lines: 0)
    }

    func testABlockKeepsTheShapesOfItsBackgroundsUntilTheyDiffer() throws {
        prepareDesktopText()
        let type = try Typesetter(palette: Palette(file: nil, name: "light"), images: Images(icons: nil, media: nil))
        let first = placed("accent", on: type), second = placed("green", on: type)
        XCTAssertTrue(first.block === second.block)
        XCTAssertNil(first.block.figures)
        let shapes = first.backgrounds
        XCTAssertEqual(shapes.count, 1)
        let kept = try XCTUnwrap(first.block.figures)
        XCTAssertTrue(kept.isMade(of: first.content.backgrounds, width: first.width, align: first.align))
        XCTAssertFalse(kept.isMade(of: first.content.backgrounds, width: first.width + 1, align: first.align))
        XCTAssertFalse(kept.isMade(of: first.content.backgrounds, width: first.width, align: .end))
        XCTAssertFalse(kept.isMade(of: second.content.backgrounds, width: second.width, align: second.align))
        XCTAssertNotEqual(second.backgrounds.first?.color, shapes.first?.color)
        XCTAssertEqual(first.backgrounds.first?.color, shapes.first?.color)
    }
}
