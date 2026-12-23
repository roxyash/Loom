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
    private static let reachMargin = 0.01

    func childrenReach(_ p: CGPoint, in e: Element, _ look: Look) -> Bool {
        !swipes.isEmpty || !reach(of: e, look).area.misses(p, by: Self.reachMargin)
    }

    func reach(of e: Element, _ look: Look) -> Reach {
        if !e.touched, let known = look.reach { return known }
        var reach = Reach.everywhere
        if !e.isLazy {
            reach = Reach(area: .nowhere, isStill: e.kind != .fits && e.style.cube == .null && !headers.mayPin(in: e))
            for child in e.children {
                reach.join(outerReach(of: child))
            }
        }
        look.reach = reach
        e.touched = false
        return reach
    }

    private func outerReach(of child: Element) -> Reach {
        let look = look(child), nowhere = Reach(area: .nowhere, isStill: true)
        if look.skipped { return nowhere }
        let inner = !child.hasChildren || look.bounded ? nowhere : reach(of: child, look)
        if child.kind.isTransparent { return inner }
        if cubes.rest(child) != nil { return .everywhere }
        var outer = ownReach(child, look)
        outer.join(inner)
        guard look.moves(child) else {
            let x = child.frame.origin.x.native, y = child.frame.origin.y.native, own = outer.area
            outer.area = Area(left: own.left + x, top: own.top + y, right: own.right + x, bottom: own.bottom + y)
            return outer
        }
        let pose = Self.pose(child)
        outer.area = pose.area(outer.area.rect)
        outer.spill *= max(1, pose.magnitude)
        return outer.area.width.isFinite && outer.area.height.isFinite ? outer : .everywhere
    }
}
