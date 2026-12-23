import XCTest
@testable import LoomCompiler

final class SourceIdentityTests: XCTestCase {
    func testOnlyTheSameBytesAreTheSameSource() {
        for length in [0, 1, 15, 16, 17, 64, 1000] {
            let source = String(repeating: "x", count: length)
            XCTAssertTrue(LoomCompiler.identicalSource(source, String(repeating: "x", count: length)), "\(length)")
            XCTAssertFalse(LoomCompiler.identicalSource(source, source + "x"), "\(length)")
            XCTAssertFalse(LoomCompiler.identicalSource(source + "x", source), "\(length)")
            for place in Set([0, length / 2, length - 1]) where place >= 0 && place < length {
                let changed = String(repeating: "x", count: place) + "y" + String(repeating: "x", count: length - place - 1)
                XCTAssertFalse(LoomCompiler.identicalSource(source, changed), "\(length) at \(place)")
            }
        }
    }

    func testEqualLettersWrittenInTwoWaysAreDifferentSources() {
        let pairs = [("caf\u{e9}", "cafe\u{301}"), ("a\u{323}\u{307}", "a\u{307}\u{323}")]
        for (first, second) in pairs {
            XCTAssertEqual(first, second)
            XCTAssertFalse(LoomCompiler.identicalSource(first, second))
            XCTAssertTrue(LoomCompiler.identicalSource(first, String(decoding: Array(first.utf8), as: UTF8.self)))
        }
    }
}
