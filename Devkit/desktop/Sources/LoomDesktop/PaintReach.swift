import Foundation
import LoomCore

struct Reach {
    static let everywhere = Reach(area: .everywhere, isStill: false)
    private static let mostAnimated = 32

    var area: Area
    var spill = 0.0
    private(set) var isStill: Bool
    private(set) var animated: [Element] = []

    init(area: Area, spill: Double = 0, isStill: Bool, animated: [Element] = []) {
        (self.area, self.spill, self.isStill, self.animated) = (area, spill, isStill, animated)
    }

    mutating func join(_ o: Reach) {
        area = area.joined(o.area)
        spill = max(spill, o.spill)
        isStill = isStill && o.isStill && animated.count + o.animated.count <= Self.mostAnimated
        if !isStill { animated = [] } else if animated.isEmpty { animated = o.animated } else { animated += o.animated }
    }
}

extension Painter {
    private static let paintMargin = 60.0

    func isOutOfSight(_ e: Element, _ look: Look, _ canvas: Canvas, _ visible: Area) -> Bool {
        guard e.hasChildren, canvas.t.isStraight, !canvas.t.area(e.frame).touches(visible, within: Self.paintMargin) else { return false }
        var whole = ownReach(e, look)
        if !look.clips { whole.join(reach(of: e, look)) }
        guard whole.isStill, !Self.pose(e).then(canvas.t).area(whole.area.rect).touches(visible, within: Self.paintMargin + whole.spill * canvas.t.magnitude),
              whole.animated.allSatisfy(rests) else { return false }
        outOfSight += 1
        return true
    }

    func ownReach(_ e: Element, _ look: Look) -> Reach {
        Reach(area: Area(CGRect(origin: .zero, size: e.frame.size)), spill: spill(e, look), isStill: isStill(e, look), animated: animations.covers(e) ? [e] : [])
    }

    private func spill(_ e: Element, _ look: Look) -> Double {
        guard look.hasShadowStyle || look.blur > 0 || e.style.shadow > 0 else { return 0 }
        let cast = shadow(e, nil).map { 3 * $0.radius + max(abs($0.dx), abs($0.dy)) } ?? 4 * Double(e.style.shadow)
        return cast + 3 * look.blur
    }

    private func isStill(_ e: Element, _ look: Look) -> Bool {
        guard !animations.isTimed(e) else { return false }
        if !e.hasChildren || look.clips && look.children == nil { return true }
        switch e.kind {
        case .vstack, .hstack, .zstack, .button, .grid, .wrap: break
        default: return false
        }
        guard !look.bounded, look.children == nil, look.blend == nil, look.effect == nil, !look.oneSided, !look.guarded, !look.groups, !look.hasParticleOverlay, !look.isShaded,
              !look.hasMask else { return false }
        let s = e.style
        return s.backdrop == .null && s.shader == .null && Wallpaper(s.gradient, palette) == nil
    }
}
