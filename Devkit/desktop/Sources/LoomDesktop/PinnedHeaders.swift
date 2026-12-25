import Foundation
import LoomCore

struct PinnedRow {
    let row: Element
    let views: [Element]
    let dy: CGFloat

    init?(_ loop: Element) {
        guard loop.kind == .forEach else { return nil }
        self.init(loop, loop.pinnedHeader)
    }

    init?(_ loop: Element, _ pin: (row: Element, dy: CGFloat)?) {
        guard let pin else { return nil }
        var node = loop.parent
        while let parent = node, parent.kind.isTransparent {
            if parent.kind == .forEach { return nil }
            node = parent.parent
        }
        (row, views, dy) = (pin.row, loop.stickyViews(in: pin.row), pin.dy)
    }

    func canvas(_ canvas: Canvas, slid: CGFloat) -> Canvas {
        var shifted = canvas
        shifted.t = canvas.t.moved(0, Double(dy + slid))
        return shifted
    }

    func content(_ p: CGPoint) -> CGPoint { CGPoint(x: p.x, y: p.y - dy) }

    func moves(_ child: Element) -> Bool { views.contains { $0 === child } }

    static func holding(_ child: Element, in parent: Element) -> PinnedRow? {
        guard let pin = around(parent), pin.moves(child) else { return nil }
        return pin
    }

    static func loop(around parent: Element) -> Element? {
        var loop = parent
        while loop.kind != .forEach {
            guard loop.kind.isTransparent, let next = loop.parent else { return nil }
            loop = next
        }
        return loop
    }

    static func around(_ parent: Element) -> PinnedRow? { loop(around: parent).flatMap { PinnedRow($0) } }

    static func shift(of e: Element) -> CGFloat {
        var child = e
        while let parent = child.parent, parent.kind.isTransparent {
            if let pin = holding(child, in: parent) { return pin.dy }
            child = parent
        }
        return 0
    }
}

extension Painter {
    func pin(of loop: Element) -> PinnedRow? {
        guard loop.kind == .forEach else { return nil }
        if let known = framePins?[ObjectIdentifier(loop)] { return known }
        let pin = PinnedRow(loop, headers.pinnedHeader(of: loop))
        framePins?[ObjectIdentifier(loop)] = .some(pin)
        return pin
    }

    func pin(around parent: Element) -> PinnedRow? { headers.mayHoldHeader(parent) ? PinnedRow.loop(around: parent).flatMap(pin(of:)) : nil }

    func pins(in list: Element) -> [PinnedRow] {
        guard headers.mayPin(in: list) else { return [] }
        carry.hold()
        var found: [PinnedRow] = []
        func visit(_ e: Element) {
            for child in e.children where child.kind.isTransparent {
                if child.kind != .forEach { visit(child) } else if let pin = pin(of: child) { found.append(pin) }
            }
        }
        visit(list)
        return found
    }

    func paints(_ e: Element, at p: CGPoint, in row: Element) -> Bool {
        let look = look(e)
        let covered = covers(e, look, at: p)
        guard covered || look.draws else { return false }
        var node: Element? = e
        while let x = node, x !== row {
            if x.style.opacity <= 0.001 { return false }
            node = x.parent
        }
        return covered || e.kind != .text || type.placed(e).covers(p)
    }

    private func covers(_ e: Element, _ look: Look, at p: CGPoint) -> Bool {
        let size = e.frame.size
        func onEdge(_ width: CGFloat) -> Bool {
            width > 0 && (p.x < width || p.y < width || p.x >= size.width - width || p.y >= size.height - width)
        }
        switch look.surface {
        case .none where !look.hasStateColor: return false
        case let .plain(ink, border, edge) where !look.hasStateColor:
            if (ink?.a ?? 0) > 0 { return true }
            return edge.a > 0 && onEdge(CGFloat(border))
        default:
            let s = e.style
            if !s.pathData.isEmpty || s.gradient != .null || s.backdrop != .null || s.mask != .null || s.shader != .null { return true }
            if (ink(e)?.a ?? 0) > 0 { return true }
            guard palette.ink(s.borderColor, "separator").a > 0 else { return false }
            if s.borderSides.fields != nil { return Insets(borderSides: s.borderSides).borderRects(in: size).contains { $0.contains(p) } }
            return onEdge(s.borderWidth)
        }
    }
}

extension Affine {
    func pinned(_ child: Element, in parent: Element) -> Affine {
        guard let pin = PinnedRow.holding(child, in: parent) else { return self }
        return then(.translation(0, Double(pin.dy)))
    }
}
