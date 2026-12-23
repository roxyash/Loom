import XCTest
@testable import LoomDesktop

final class TextCutterTests: XCTestCase {
    func testPiecesEqualTheDecodedUnits() {
        for text in ["plain", "Привет, как дела?", "a👋🏽b e\u{301}é", "👨‍👩‍👧 family", "שלום abc", "", "\u{10ffff}x"] {
            let units = Array(text.utf16)
            var cutter = TextCutter(text)
            for start in 0...units.count {
                for end in start...units.count {
                    XCTAssertEqual(Array(cutter.piece(start..<end).utf16), Array(String(decoding: units[start..<end], as: UTF16.self).utf16), "\(text) \(start) \(end)")
                }
            }
        }
    }

    func testNeighbouringPiecesCoverTheText() {
        let text = "Встретимся на станции 👋 завтра", length = text.utf16.count
        var cutter = TextCutter(text)
        let pieces = [0..<14, 14..<21, 21..<length].map { cutter.piece($0) }
        XCTAssertEqual(pieces.joined(), text)
        XCTAssertEqual(pieces[1], "станции")
    }
}
