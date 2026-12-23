import Foundation
import LoomCore

struct DrawnReach {
    private static let mostAnimated = 32

    private(set) var spill: Double
    private(set) var isStill: Bool
    private(set) var animated: [Element]

    mutating func join(_ o: DrawnReach, scale: Double = 1) {
        spill = max(spill, o.spill * scale)
        isStill = isStill && o.isStill && animated.count + o.animated.count <= Self.mostAnimated
        if !isStill { animated = [] } else if animated.isEmpty { animated = o.animated } else { animated += o.animated }
    }
}

extension Painter {
    private static let paintMargin = 60.0

    @inline(__always)
    static func isFar(_ e: Element, _ canvas: Canvas, _ visible: Area) -> Bool {
        e.hasChildren && canvas.t.isStraight && !canvas.t.area(e.frame).touches(visible, within: paintMargin)
    }

    func isOutOfSight(_ e: Element, _ look: Look, _ canvas: Canvas, _ visible: Area) -> Bool {
        if e.touched {
            (look.reach, look.drawn, e.touched) = (nil, nil, false)
            return false
        }
        var area = Area(CGRect(origin: .zero, size: e.frame.size))
        if !look.clips { area = area.joined(reach(of: e, look)) }
        guard area.width.isFinite, area.height.isFinite else { return false }
        let drawn = look.drawn ?? drawn(e, look)
        look.drawn = drawn
        let place = look.moves(e) ? Self.pose(e).then(canvas.t) : canvas.t.moved(e.frame.origin.x.native, e.frame.origin.y.native)
        guard drawn.isStill, !place.area(area.rect).touches(visible, within: Self.paintMargin + drawn.spill * canvas.t.magnitude),
              drawn.animated.allSatisfy(rests) else { return false }
        outOfSight += 1
        return true
    }

    func drawn(_ e: Element, _ look: Look) -> DrawnReach {
        var drawn = DrawnReach(spill: spill(look), isStill: isStill(e, look), animated: animations.covers(e) ? [e] : [])
        if drawn.isStill, !look.clips { join(e, into: &drawn) }
        return drawn
    }

    private func join(_ e: Element, into drawn: inout DrawnReach) {
        for child in e.children where drawn.isStill {
            let look = look(child)
            if look.skipped { continue }
            if child.kind.isTransparent { join(child, into: &drawn) } else { drawn.join(self.drawn(child, look), scale: look.moves(child) ? max(1, Self.pose(child).magnitude) : 1) }
        }
    }

    private func spill(_ look: Look) -> Double {
        let cast = look.shadow.map { 3 * Double($0.plan.radius) + max(abs(Double($0.plan.offset.width)), abs(Double($0.plan.offset.height))) } ?? 0
        return cast + 3 * look.blur
    }

    private func isStill(_ e: Element, _ look: Look) -> Bool {
        guard !animations.isTimed(e) else { return false }
        if !e.hasChildren || look.clips && look.children == nil { return true }
        switch e.kind {
        case .vstack, .hstack, .zstack, .button, .grid, .wrap: break
        default: return false
        }
        guard !look.bounded, look.children == nil, look.blend == nil, look.effect == nil, !look.oneSided, !look.guarded, !look.groups, !look.hasParticleOverlay,
              !look.isShaded, !look.hasMask else { return false }
        let s = e.style
        return s.replicate == .null && s.cube == .null && s.backdrop == .null && s.shader == .null && Wallpaper(s.gradient, palette) == nil
    }
}
