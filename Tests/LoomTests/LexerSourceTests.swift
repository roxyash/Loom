import XCTest
@testable import LoomCompiler

final class LexerSourceTests: XCTestCase {
    func testTokensKeepTheirPlacesWhateverTheSourceHolds() throws {
        for special in [0, 1, 127, 128, 129, 400] {
            for padding in [0, 600] {
                for letter in ["é", "漢", "👩‍👩‍👧", "\r\n"] {
                    let text = String(repeating: letter, count: special)
                    let source = String(repeating: " ", count: padding) + "Text(\"" + text + "\") after 12"
                    let label = "\(special) of \(letter.debugDescription) after \(padding) spaces"
                    var lexer = Lexer(source)
                    let tokens = try lexer.tokens()
                    XCTAssertEqual(tokens.map(\.kind), [.ident("Text"), .symbol("("), .string(text), .symbol(")"), .ident("after"), .number(12, isInt: true), .eof], label)
                    let units = Array(source.utf16)
                    XCTAssertEqual(tokens.last?.end, units.count, label)
                    for token in tokens {
                        guard case let .ident(name) = token.kind else { continue }
                        XCTAssertEqual(String(decoding: units[token.loc.offset..<token.end], as: UTF16.self), name, label)
                    }
                    XCTAssertEqual(tokens.last?.loc.line, letter == "\r\n" ? special + 1 : 1, label)
                }
            }
        }
    }
}
