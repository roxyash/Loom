import Foundation
import LoomCore

struct GrowingText {
    private static let shortest = 1024
    private static let longest = 32_768
    private static let brokenAgain = 3

    let key: Typesetter.Key
    let layout: TextLayout

    init?(_ key: Typesetter.Key, _ layout: TextLayout) {
        guard Self.streams(key) else { return nil }
        (self.key, self.layout) = (key, layout)
    }

    private static func streams(_ key: Typesetter.Key) -> Bool {
        let length = key.spans.reduce(0) { $0 + $1.text.utf8.count }
        return (shortest...longest).contains(length) && key.quotes.isEmpty && key.limit == 0 && key.truncation == .end && key.indent == 0
            && !key.editing && !key.secret
    }

    func continued(to next: Typesetter.Key, shaper: HostTextShaper) -> TextLayout? {
        guard Self.streams(next), next.width == key.width, next.lineHeight == key.lineHeight, next.natural == key.natural, next.base == key.base,
              next.base != nil || next.spans.first?.face == key.spans.first?.face, let (kept, start) = resume(in: next) else { return nil }
        var tail = next
        tail.base = layout.face
        tail.spans = Self.dropping(start, from: next.spans)
        return TextLayout(keeping: kept, of: layout, then: TextLayout(tail, shaper: shaper), from: start, width: CGFloat(next.width))
    }

    private func resume(in next: Typesetter.Key) -> (lines: Int, start: Int)? {
        let bounds = layout.bounds, same = Self.sharedBytes(key.spans, next.spans)
        let text = Array(next.spans.map(\.text).joined().utf8.prefix(same))
        var kept = bounds.count - Self.brokenAgain
        while kept > 0 {
            let start = bounds[kept].lowerBound
            if bounds[kept + 1].lowerBound <= same, text[start - 1] == 0x20, Self.isLetter(text[start]) {
                let paragraph = Self.paragraph(of: start, in: text), run = max(paragraph, Self.run(of: start, in: next.spans))
                if Self.isLetter(text[paragraph]), Self.isLetter(text[run]) { return (kept, start) }
            }
            kept -= 1
        }
        return nil
    }

    private static func isLetter(_ byte: UInt8) -> Bool { (0x61...0x7A).contains(byte | 0x20) }

    private static func paragraph(of start: Int, in text: [UInt8]) -> Int {
        var index = start
        while index > 0 {
            let last = text[index - 1]
            if (0x0A...0x0D).contains(last) || index > 1 && last == 0x85 && text[index - 2] == 0xC2 { return index }
            if index > 2, last == 0xA8 || last == 0xA9, text[index - 2] == 0x80, text[index - 3] == 0xE2 { return index }
            index -= 1
        }
        return 0
    }

    private static func run(of start: Int, in spans: [Span]) -> Int {
        var first = 0, end = 0
        for (index, span) in spans.enumerated() {
            if index > 0, !span.isShaped(with: spans[index - 1]) { first = end }
            end += span.text.utf8.count
            if start < end { break }
        }
        return first
    }

    static func sharedBytes(_ old: [Span], _ new: [Span]) -> Int {
        var bytes = 0
        for (a, b) in zip(old, new) {
            if a == b {
                bytes += a.text.utf8.count
                continue
            }
            guard a.isShaped(with: b) else { break }
            return bytes + zip(a.text.utf8, b.text.utf8).prefix { $0 == $1 }.count
        }
        return bytes
    }

    static func dropping(_ count: Int, from spans: [Span]) -> [Span] {
        var left = count
        var rest: [Span] = []
        for var span in spans {
            let length = span.text.utf8.count
            if left >= length {
                left -= length
                continue
            }
            if left > 0 {
                span.text = String(span.text.utf8.dropFirst(left)) ?? span.text
                left = 0
            }
            rest.append(span)
        }
        return rest
    }
}

private extension Span {
    func isShaped(with other: Span) -> Bool {
        face == other.face && flags & 1 == other.flags & 1 && kern == other.kern && attachment == nil && other.attachment == nil
    }
}
