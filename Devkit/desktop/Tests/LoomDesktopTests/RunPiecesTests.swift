import XCTest
@testable import LoomDesktop

final class RunPiecesTests: XCTestCase {
    private let texts = ["", "plain words", "привет мир", "日本語 テスト", "a\u{1f44b}\u{1f3fd}b\u{1f389}", "e\u{301}\u{1f468}\u{200d}\u{1f469}\u{200d}\u{1f467} ندعم ok"]

    func testEveryPieceIsTheOneCutFromUTF16() {
        for text in texts {
            let units = Array(text.utf16)
            var pieces = RunPieces(text)
            for location in 0...units.count {
                for end in location...units.count {
                    let expected = String(decoding: units[location..<end], as: UTF16.self)
                    let found = pieces.piece(location, end - location)
                    XCTAssertEqual(found.map { Array($0.utf8) }, Array(expected.utf8), "\(text) \(location)..<\(end)")
                }
            }
        }
    }

    func testRunsOutsideTheTextAreLeftOut() {
        var pieces = RunPieces("день")
        XCTAssertNil(pieces.piece(-1, 2))
        XCTAssertNil(pieces.piece(1, -1))
        XCTAssertNil(pieces.piece(3, 2))
        XCTAssertNil(pieces.piece(5, 0))
        XCTAssertNil(pieces.piece(1, .max))
        XCTAssertEqual(pieces.piece(4, 0), "")
    }

    func testRunsInOrderWalkTheTextOnce() {
        let text = String(repeating: "слово \u{1f389} ", count: 500), length = text.utf16.count
        var pieces = RunPieces(text), joined = ""
        for location in stride(from: 0, to: length, by: 9) { joined += pieces.piece(location, min(9, length - location)) ?? "" }
        XCTAssertEqual(joined, text)
        XCTAssertEqual(pieces.walked, text.unicodeScalars.count)
    }
}
