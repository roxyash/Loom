import LoomCore
import LoomGeometry

extension Area {
    func joined(_ o: Area) -> Area {
        Area(left: min(left, o.left), top: min(top, o.top), right: max(right, o.right), bottom: max(bottom, o.bottom))
    }

    func misses(_ p: CGPoint, by margin: Double) -> Bool {
        let x = p.x.native, y = p.y.native
        return x < left - margin || y < top - margin || x > right + margin || y > bottom + margin
    }
}

extension Painter {
    static let reachMargin = 0.01

    func childrenReach(_ p: CGPoint, in e: Element, _ look: Look) -> Bool {
        !swipes.isEmpty || !reach(of: e, look).area.misses(p, by: Self.reachMargin)
    }

    private func reach(of e: Element, _ look: Look) -> Reach {
        renew(e, look)
        if let known = look.reach { return known }
        var reach = Reach.everywhere
        if !e.isLazy {
            reach = Reach(isStill: !headers.mayPin(in: e))
            for child in e.children { reach.join(outerReach(of: child)) }
        }
        look.reach = reach
        return reach
    }

    func renew(_ e: Element, _ look: Look) {
        if e.touched { (look.reach, look.rows, e.touched) = (nil, nil, false) }
    }

    func outerReach(of child: Element) -> Reach {
        let look = look(child)
        if look.skipped { return Reach() }
        let inner = !child.hasChildren || look.bounded ? Reach() : reach(of: child, look)
        if child.kind.isTransparent { return inner }
        if look.holdsBody || cubes.rest(child) != nil { return .everywhere }
        var outer = Reach(area: Area(CGRect(origin: .zero, size: child.frame.size)), spill: look.spill, isStill: look.children == nil && (child.hasChildren ? look.clips || look.isBox : look.path == nil))
        if animations.owns(child) { outer.animated = [child] }
        outer.join(inner)
        guard look.moves(child) else {
            let x = child.frame.origin.x.native, y = child.frame.origin.y.native, own = outer.area
            outer.area = Area(left: own.left + x, top: own.top + y, right: own.right + x, bottom: own.bottom + y)
            return outer
        }
        let pose = Self.pose(child, nil)
        outer.area = pose.area(outer.area.rect)
        outer.spill *= max(1, pose.magnitude)
        return outer.area.width.isFinite && outer.area.height.isFinite ? outer : .everywhere
    }
}
