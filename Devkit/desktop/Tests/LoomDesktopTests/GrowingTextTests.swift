@testable import LoomDesktop
import XCTest

final class GrowingTextTests: XCTestCase {
    private let face = Face(family: Palette.system, size: 14, weight: 400), bold = Face(family: Palette.system, size: 14, weight: 600)
    private var type: Typesetter!

    override func setUpWithError() throws {
        prepareDesktopText()
        type = try Typesetter(palette: Palette(file: nil, name: "light"), images: Images(icons: nil, media: nil))
    }

    private func check(_ made: TextLayout, _ key: Typesetter.Key, _ message: String = "", line: UInt = #line) {
        let whole = TextLayout(key, shaper: type.shaper)
        XCTAssertEqual(made.bounds, whole.bounds, message, line: line)
        XCTAssertEqual(made.size, whole.size, message, line: line)
        XCTAssertEqual(made.baselines, whole.baselines, line: line)
        XCTAssertEqual(made.middles, whole.middles, line: line)
        XCTAssertEqual(made.insets, whole.insets, line: line)
        for (a, b) in zip(made.lineMetrics, whole.lineMetrics) {
            XCTAssertEqual(a.width, b.width, accuracy: 0.02, message, line: line)
            XCTAssertEqual(a.trailingWhitespace, b.trailingWhitespace, accuracy: 0.02, message, line: line)
            XCTAssertEqual([a.ascent, a.descent, a.leading], [b.ascent, b.descent, b.leading], message, line: line)
        }
        XCTAssertEqual(made.flowsRightToLeft, whole.flowsRightToLeft, message, line: line)
        XCTAssertEqual(made.rightToLeft, whole.rightToLeft, line: line)
        XCTAssertEqual(made.cuts.count, whole.cuts.count, line: line)
        XCTAssertEqual([made.height, made.ascent, made.descent], [whole.height, whole.ascent, whole.descent], line: line)
        XCTAssertEqual(made.truncated, whole.truncated, line: line)
    }

    func testAGrowingAnswerBreaksOnlyItsEnd() throws {
        let words = String(repeating: "the meeting moved to Thursday so please check ", count: 40)
        var key = Typesetter.Key(spans: [Span(text: words, face: face)], width: 300)
        let first = try XCTUnwrap(GrowingText(key, TextLayout(key, shaper: type.shaper)))
        key.spans[0].text += "one more word"
        let next = try XCTUnwrap(first.continued(to: key, shaper: type.shaper))
        check(next, key)
        XCTAssertFalse(type.shaper.paragraphs.known.keys.contains { $0.text == key.spans[0].text && $0.face == 1 })
    }

    func testTheTypesetterShapesOnlyTheEndOfAStream() {
        let words = String(repeating: "the meeting moved to Thursday so please check ", count: 40)
        func isShaped(_ text: String) -> Bool { type.shaper.paragraphs.known.keys.contains { $0.text == text } }
        XCTAssertGreaterThan(type.block(.init(spans: [Span(text: words, face: face)], width: 300)).lines, 5)
        XCTAssertTrue(isShaped(words))
        let block = type.block(.init(spans: [Span(text: words + "and more", face: face)], width: 300))
        XCTAssertFalse(isShaped(words + "and more"))
        XCTAssertEqual(block.end(block.lines - 1), words.utf8.count + 8)
    }

    func testAContinuedLayoutEqualsAWholeOneForRandomStreams() {
        let words = ["the", "meeting", "moved", "extraordinarily", "привет", "عندما", "نلتقي", "🎉", "👍🏽", "日本語", "テスト", "ok,", "(yes)", "a-b", "\"quote\"", "12.5", "x\n", "End.\n\nNext", "\u{2028}", "שלום"]
        var random = SeededGenerator(state: 7), continued = 0
        for round in 0..<150 {
            func span() -> Span {
                var span = Span(text: (0..<Int.random(in: 1..<14, using: &random)).map { _ in words.randomElement(using: &random)! }.joined(separator: " ") + " ", face: Bool.random(using: &random) ? face : bold)
                span.flags = Int.random(in: 0..<5, using: &random) == 0 ? 1 : 0
                span.gap = Int.random(in: 0..<8, using: &random) == 0 ? 4 : 0
                return span
            }
            var key = Typesetter.Key(spans: [Span(text: "Hello there ", face: face)] + (0..<30).map { _ in span() }, width: Double(Int.random(in: 120..<500, using: &random)))
            key.natural = round % 3 == 0
            if round % 4 == 0 { key.lineHeight = 21.5 }
            var known = GrowingText(key.unpainted, TextLayout(key.unpainted, shaper: type.shaper))
            for step in 0..<8 {
                if step % 3 == 2 { key.spans.removeLast() } else if step % 3 == 1 { key.spans[key.spans.count - 1].text += words.randomElement(using: &random)! }
                key.spans.append(span())
                let next = key.unpainted
                let made = known?.continued(to: next, shaper: type.shaper)
                if let made {
                    continued += 1
                    check(made, next, "round \(round) step \(step)")
                }
                known = GrowingText(next, made ?? TextLayout(next, shaper: type.shaper))
            }
        }
        XCTAssertGreaterThan(continued, 500)
    }

    func testAnEarlierChangeAnotherWidthOrALimitBreaksTheWholeText() throws {
        let words = String(repeating: "the meeting moved to Thursday so please check ", count: 40)
        let key = Typesetter.Key(spans: [Span(text: words, face: face)], width: 300)
        let known = try XCTUnwrap(GrowingText(key, TextLayout(key, shaper: type.shaper)))
        var changed = key
        changed.spans[0].text = "Now " + words
        XCTAssertNil(known.continued(to: changed, shaper: type.shaper))
        for change: (inout Typesetter.Key) -> Void in [{ $0.width = 301 }, { $0.limit = 4 }, { $0.lineHeight = 30 }, { $0.natural = true }, { $0.indent = 5 }, { $0.editing = true }, { $0.secret = true }] {
            var other = key
            change(&other)
            XCTAssertNil(known.continued(to: other, shaper: type.shaper))
        }
    }
}

private struct SeededGenerator: RandomNumberGenerator {
    var state: UInt64

    mutating func next() -> UInt64 {
        state = state &* 6364136223846793005 &+ 1442695040888963407
        return state ^ state >> 29
    }
}
