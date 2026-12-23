import CLoomHost
import Foundation
import LoomCore

final class LetterFlight {
    private struct Letter {
        let piece: LoomTextPiece
        let frame: CGRect
        var turn = Affine()
        var shift = CGPoint.zero
    }

    static let maxLetters = 4000

    let frames: [CGRect]
    private(set) var isActive = true
    private let link: ElementLink
    private let placed: Typesetter.Placed
    private var letters: [Letter]

    init?(_ placed: Typesetter.Placed, of e: Element) {
        guard Self.splits(placed), let letters = Self.letters(of: placed), !letters.isEmpty else { return nil }
        link = e.link
        self.placed = placed
        self.letters = letters
        frames = letters.map(\.frame)
    }

    deinit { end() }

    static func splits(_ placed: Typesetter.Placed) -> Bool {
        placed.content.splits && !placed.content.secret && placed.block.strikes.isEmpty && !placed.content.spans.contains { $0.flags & 6 != 0 }
    }

    private static func letters(of placed: Typesetter.Placed) -> [Letter]? {
        let block = placed.block, text = placed.text, bytes = text.utf8
        var ranges: [(line: Int, bytes: Range<Int>)] = [], letters: [Letter] = []
        func index(_ byte: Int) -> String.Index { bytes.index(bytes.startIndex, offsetBy: min(byte, bytes.count)) }
        func add(_ piece: LoomTextPiece, _ line: Int, _ left: Double, _ right: Double) {
            guard piece.id != 0, left < right else { return loom_text_free(piece.id) }
            let x = Double(placed.origin.x) + block.lead(line, width: placed.width, align: placed.align) + left
            let y = Double(placed.origin.y) + block.baselines[line] - block.ascent
            letters.append(Letter(piece: piece, frame: CGRect(x: x, y: y, width: max(1, right - left), height: max(1, block.ascent + block.descent))))
        }
        for line in 0..<block.lines {
            let start = block.start(line), cut = line == block.lines - 1 ? block.cut : nil
            var from = start
            for letter in text[index(start)..<index(max(start, block.end(line)))] {
                let next = from + letter.utf8.count
                defer { from = next }
                guard cut?.contains(from) != true, !letter.isWhitespace else { continue }
                if let last = ranges.last, last.line == line, last.bytes.upperBound == from, block.glyph(line, from).start < from {
                    ranges[ranges.count - 1].bytes = last.bytes.lowerBound..<next
                } else {
                    ranges.append((line, from..<next))
                }
                guard ranges.count <= maxLetters else { return nil }
            }
        }
        for (line, bytes) in ranges {
            let extent = block.extent(line, bytes)
            add(loom_text_piece(block.id, UInt32(bytes.lowerBound), UInt32(bytes.upperBound), false), line, extent.left, extent.right)
        }
        if let cut = block.cut {
            let line = block.lines - 1, edges = block.glyph(line, cut.lowerBound)
            add(loom_text_piece(block.id, 0, 0, true), line, edges.left, edges.right)
        }
        return letters
    }

    func shows(_ next: Typesetter.Placed, of e: Element) -> Bool {
        guard isActive, link === e.link, e.style.glyphRange.isNull, Self.splits(next), next.origin == placed.origin, next.width == placed.width, next.align == placed.align, next.content.tint == placed.content.tint else { return false }
        return next.block === placed.block || next.content.spans == placed.content.spans && next.block.size == placed.block.size && next.block.widths == placed.block.widths
    }

    func move(_ i: Int, dx: CGFloat, dy: CGFloat, cos: CGFloat, sin: CGFloat) {
        guard letters.indices.contains(i) else { return }
        letters[i].turn = Affine(a: Double(cos), b: Double(sin), c: Double(-sin), d: Double(cos))
        letters[i].shift = CGPoint(x: dx, y: dy)
    }

    func end() {
        isActive = false
        for letter in letters { loom_text_free(letter.piece.id) }
        letters = []
    }

    func draw(_ c: Canvas, _ visible: Area) {
        for letter in letters {
            let x = Double(letter.frame.midX), y = Double(letter.frame.midY), reach = letter.frame.insetBy(dx: -letter.frame.height, dy: -letter.frame.height)
            let away = Affine.translation(-x, -y), back = Affine.translation(x + Double(letter.shift.x), y + Double(letter.shift.y))
            var turned = c
            turned.t = away.then(letter.turn).then(back).then(c.t)
            guard turned.t.area(reach).touches(visible) else { continue }
            if turned.turned(visible, { inner, _ in inner.textPiece(letter.piece, of: placed) }) { continue }
            if !turned.t.isStraight { turned.t = away.then(back).then(c.t) }
            turned.textPiece(letter.piece, of: placed)
        }
    }
}

extension Painter {
    func flight(of e: Element) -> LetterFlight? {
        guard e.kind == .text, e.style.glyphRange.isNull, selection?.element !== e, e.frame.width > 0, e.frame.height > 0 else { return nil }
        let look = look(e), padding = look.padding
        guard look.path == nil, look.effect == nil, look.changes?.isStill != false else { return nil }
        let inner = CGRect(x: padding.leading, y: padding.top, width: max(0, e.frame.width - padding.horizontal), height: max(0, e.frame.height - padding.top - padding.bottom))
        return LetterFlight(placed(e, look, inner), of: e)
    }

    func flies(_ e: Element, _ look: Look, _ placed: Typesetter.Placed, _ c: Canvas, _ visible: Area) -> Bool {
        guard look.holdsBody, let flight = bodies?.flight(of: e) else { return false }
        guard flight.shows(placed, of: e) else {
            flight.end()
            return false
        }
        flight.draw(c, visible)
        return true
    }
}
