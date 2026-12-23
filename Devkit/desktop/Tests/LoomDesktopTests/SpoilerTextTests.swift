@testable import LoomDesktop
import LoomCompiler
import LoomCore
import XCTest

final class SpoilerTextTests: XCTestCase {
    func testAHiddenSpoilerKeepsItsTextUntilItIsRevealed() throws {
        let size = CGSize(width: 200, height: 60)
        let screen = try Screen(document: LoomCompiler.compile("Text(spans: [[\"text\": \"a \"], [\"text\": \"secret\", \"spoiler\": true]])"), title: "", size: size, state: [:])
        screen.frame(size, scale: 1, time: 0)
        let e = try XCTUnwrap(screen.hit(CGPoint(x: 5, y: 5)) { $0.kind == .text }?.element ?? screen.runtime.root)
        let look = screen.painter.look(e), width = e.frame.width
        XCTAssertEqual(e.kind, .text)
        XCTAssertTrue(look.text(e, screen.type, width: width) === look.text(e, screen.type, width: width))
        screen.type.spoilers.reveal(e)
        screen.type.spoilers.time = 0.1
        let half = look.text(e, screen.type, width: width).content.marks.first(where: \.spoiler)?.shown ?? 0
        screen.type.spoilers.time = 0.2
        let whole = look.text(e, screen.type, width: width).content.marks.first(where: \.spoiler)?.shown ?? 0
        XCTAssertTrue(half > 0 && half < 1)
        XCTAssertEqual(whole, 1)
    }
}
