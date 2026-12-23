import CLoomHost
import LoomCore

final class StillDrawing {
    let id: UInt64
    let generation: Int
    let scale: Double
    let texts: [TextBlock]

    init(id: UInt64, generation: Int, scale: Double, texts: [TextBlock]) {
        (self.id, self.generation, self.scale, self.texts) = (id, generation, scale, texts)
    }

    deinit { loom_record_free(id) }
}

enum CellContent {
    case unknown
    case seen
    case changing
    case waiting
    case still(StillDrawing?)
}

struct CellRecording {
    var texts: [TextBlock] = []
    var isWhole = true
    var isStill = true
}

extension Painter {
    private static let offscreenMargin = 60.0

    static func isGridCell(_ e: Element) -> Bool {
        guard var above = e.parent else { return false }
        if e.kind.isTransparent { return above.isLazyGrid }
        while above.kind.isTransparent {
            if above.isLazyGrid { return true }
            guard let next = above.parent else { return false }
            above = next
        }
        return false
    }

    func drawContent(_ e: Element, _ look: Look, _ canvas: Canvas, _ visible: Area) {
        guard look.isGridCell, recording == nil, !keepsChanging(e, look), isUnmoved, canvas.isPlain, drawStill(e, look, canvas, visible) else {
            return drawChildren(e, canvas, visible)
        }
    }

    private func keepsChanging(_ e: Element, _ look: Look) -> Bool {
        guard case .changing = look.cell else { return false }
        return !e.touched
    }

    private func drawStill(_ e: Element, _ look: Look, _ canvas: Canvas, _ visible: Area) -> Bool {
        if case .seen = look.cell {
            _ = reach(of: e, look)
            look.cell = look.children == nil && showsPlainly(e) && e.children.allSatisfy(isStill) ? .still(nil) : .changing
            e.children.forEach(settle)
        } else if e.touched {
            look.cell = .unknown
        }
        switch look.cell {
        case .unknown:
            look.cell = .seen
            return false
        case .waiting:
            if paintCell(e, canvas, visible).isWhole { look.cell = .still(nil) }
            return true
        default: break
        }
        guard case let .still(known) = look.cell else { return false }
        let place = canvas.t, reach = reach(of: e, look)
        let area = Area(left: reach.left + place.tx, top: reach.top + place.ty, right: reach.right + place.tx, bottom: reach.bottom + place.ty)
        guard area.touches(visible, within: Self.offscreenMargin) else { return true }
        guard area.touches(visible) else { return false }
        if let known, known.generation == type.generation, known.scale == canvas.scale, loom_record_paint(known.id, place.tx, place.ty) {
            known.texts.forEach(type.keep)
            return true
        }
        guard loom_record_begin() else { return false }
        cellsPainted += 1
        var local = canvas
        local.t = Affine()
        let made = paintCell(e, local, .everywhere)
        let id = loom_record_end(place.tx, place.ty, made.isWhole && made.isStill)
        if id == 0 || !made.isStill {
            look.cell = .changing
        } else if made.isWhole {
            look.cell = .still(StillDrawing(id: id, generation: type.generation, scale: canvas.scale, texts: made.texts))
        } else {
            look.cell = .waiting
        }
        return id != 0
    }

    private func paintCell(_ e: Element, _ canvas: Canvas, _ visible: Area) -> CellRecording {
        recording = CellRecording()
        defer { recording = nil }
        drawChildren(e, canvas, visible)
        return recording ?? CellRecording()
    }

    private func settle(_ e: Element) {
        if e.touched {
            let look = look(e)
            (look.reach, look.cell) = (nil, .unknown)
            e.touched = false
        }
        e.children.forEach(settle)
    }

    private func isStill(_ e: Element) -> Bool {
        let look = look(e), s = e.style
        if look.skipped { return true }
        guard look.isPlain, look.changes == nil, look.children == nil, !look.groups, !e.rightToLeft, !e.isLazy, animations.leaves(e), showsPlainly(e), !s.hasStateContent else { return false }
        if case .custom = look.surface { return false }
        if look.clips, !look.radii(e, e.frame.size).isZero { return false }
        switch e.kind {
        case .vstack, .hstack, .zstack, .spacer, .rect, .circle, .conditional, .group, .bind, .forEach: break
        case .text:
            guard s.secretText.isEmpty, s.glyphRange.isNull, s.counter.isEmpty else { return false }
            let content = look.text(e, type, width: max(0, e.frame.width - look.padding.horizontal)).content
            guard content.marks.isEmpty, content.quotes.isEmpty, content.pictures.isEmpty else { return false }
        case .image:
            guard s.checkmark.isEmpty, s.symbol == .null else { return false }
            if case .viewport? = LoomImagePlacement(s.contentMode) { return false }
        default: return false
        }
        return e.children.allSatisfy(isStill)
    }
}

extension Canvas {
    var isPlain: Bool {
        alpha == 1 && clips.isEmpty && blend == nil && frame == nil && mixing == nil && t.a == 1 && t.d == 1 && t.b == 0 && t.c == 0
    }
}
