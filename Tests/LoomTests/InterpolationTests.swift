import LoomCore
import XCTest
@testable import LoomCompiler

final class InterpolationTests: XCTestCase {
    private func parts(_ literal: String, padding: Int = 0) throws -> [String] {
        let source = String(repeating: " ", count: padding) + literal
        var lexer = Lexer(source)
        var parser = Parser(try lexer.tokens())
        let expression = try parser.expr()
        XCTAssertEqual(parser.tok.kind, .eof, literal)
        guard case let .interpolation(parts) = expression else {
            guard case let .literal(value) = expression else { return ["?"] }
            return ["'\(value.text)'"]
        }
        return parts.map { part in
            switch part {
            case let .literal(value): return "'\(value.text)'"
            case let .ident(name, location):
                let units = Array(source.utf16)[location.offset...].prefix(name.utf16.count)
                XCTAssertEqual(String(decoding: units, as: UTF16.self), name, literal)
                return name
            case let .call(name, arguments, _): return "\(name)/\(arguments.count)"
            case let .interpolation(inner): return "(\(inner.count))"
            default: return "?"
            }
        }
    }

    private let samples: [(String, [String])] = [
        (#""plain""#, ["'plain'"]),
        (#""\(name)""#, ["name"]),
        (#""\(a)\(b)""#, ["a", "b"]),
        (#""x \(a), y \(b)!""#, ["'x '", "a", "', y '", "b", "'!'"]),
        (#""\(f((1), (2)))""#, ["f/2"]),
        (#""\(f(")", "\"", "\\"))""#, ["f/3"]),
        (#""\("in \(a) out")""#, ["(3)"]),
        (#""\("in \("deep \(a)")")""#, ["(2)"]),
        (##""\(f("""a " ) b""", 1))""##, ["f/2"]),
        ("\"\\(a /* ) \" */)\"", ["a"]),
        ("\"\\(a // ) \"\n)\"", ["a"]),
        ("\"\\(a // ) \"\r\n)\"", ["a"]),
        ("\"Привіт \\(імя) 👩‍👩‍👧 \\(b) 漢字\"", ["'Привіт '", "імя", "' 👩‍👩‍👧 '", "b", "' 漢字'"]),
        ("\"🇺🇦\\(a)\u{301}é\"", ["'🇺🇦'", "a", "'\u{301}é'"]),
        ("\"\\(f(\"👩‍👩‍👧)\", 1))\"", ["f/2"]),
        ("\"a\r\nb \\(c)\r\n\"", ["'a\r\nb '", "c", "'\r\n'"]),
    ]

    func testPartsAndPositionsOfInterpolatedStrings() throws {
        for (literal, expected) in samples {
            for padding in [0, 3, 600] {
                XCTAssertEqual(try parts(literal, padding: padding).map { Array($0.utf8) }, expected.map { Array($0.utf8) }, literal)
            }
        }
    }

    func testUnfinishedInterpolationsAreRejected() {
        for literal in [#""\(a""#, #""\(f(1)""#, #""\(a /* )""#, #""\("a)""#, #""\(a \"#] {
            XCTAssertThrowsError(try parts(literal), literal) { error in
                XCTAssertEqual((error as? CompileError)?.message, "unterminated string", literal)
            }
        }
        for literal in [#""\()""#, #""\(a b)""#] { XCTAssertThrowsError(try parts(literal), literal) }
    }
}
