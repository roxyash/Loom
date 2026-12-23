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
        !swipes.isEmpty || !reach(of: e, look).misses(p, by: Self.reachMargin)
    }

    private func reach(of e: Element, _ look: Look) -> Area {
        if !e.touched, let known = look.reach { return known }
        if case let .rows(table) = look.kept { table.isStale = true } else { look.kept = .nothing }
        look.settled = false
        if e.isLazy {
            (look.reach, look.stays, look.motions) = (.everywhere, false, 0)
        } else {
            keep(Reach(e.children.lazy.map(outerReach)), in: look)
        }
        e.touched = false
        return look.reach ?? .everywhere
    }

    private func keep(_ reach: Reach, in look: Look) {
        (look.reach, look.stays, look.motions) = (reach.area, reach.stays, reach.motions)
    }

    private func outerReach(of child: Element) -> Reach {
        let look = look(child)
        if look.skipped { return Reach() }
        var inner = Reach()
        if child.hasChildren, !look.bounded {
            let area = reach(of: child, look)
            inner = Reach(area: area, stays: look.stays, motions: look.motions)
        }
        if child.kind.isTransparent {
            inner.stays = inner.stays && child.kind != .fits && child.style.zIndex == 0
            return inner
        }
        if cubes.rest(child) != nil { return Reach(area: .everywhere, stays: false) }
        inner.stays = inner.stays && look.paintsInside && look.children == nil && child.kind != .fits && !(look.draws && child.hasChildren)
        if animations.owns(child) { inner.motions += 1 }
        let frame = child.frame, own = Area(CGRect(origin: .zero, size: frame.size)).joined(inner.area)
        guard look.moves(child) else {
            let x = frame.origin.x.native, y = frame.origin.y.native
            inner.area = Area(left: own.left + x, top: own.top + y, right: own.right + x, bottom: own.bottom + y)
            return inner
        }
        let outer = Self.pose(child).area(own.rect)
        inner.area = outer.width.isFinite && outer.height.isFinite ? outer : .everywhere
        return inner
    }

    func paintTable(of e: Element) -> RowTable? {
        guard e.children.count >= leastTableRows else { return nil }
        let look = look(e)
        if case .nothing = look.kept {
            look.kept = .waiting
            return nil
        }
        if case let .rows(known) = look.kept, e.touched || known.isStale, known.sitsOut() { return nil }
        return rowTable(of: e)
    }

    func rowTable(of e: Element) -> RowTable? {
        guard e.kind == .forEach, swipes.isEmpty, e.layoutParentKind != .fits, !raises(e) else { return nil }
        let count = e.children.count
        guard count >= leastTableRows else { return nil }
        let look = look(e)
        var old: RowTable?
        if case let .rows(known) = look.kept {
            if !e.touched, !known.isStale, known.rows.count == count { return known }
            old = known
        }
        let rows = e.children.map(outerReach)
        if old == nil {
            for row in e.children { self.look(row).settled = false }
        }
        let table = RowTable(rows, after: old) { [children = e.children] index in
            let row = children[index], look = self.look(row)
            return look.settled && row.hasChildren && !look.bounded
        }
        if e.isLazy {
            (look.reach, look.stays, look.motions) = (.everywhere, false, 0)
        } else {
            keep(Reach(table.rows), in: look)
        }
        look.kept = .rows(table)
        e.touched = false
        return table
    }
}

struct Reach {
    var area = Area.nowhere
    var stays = true
    var motions: Int32 = 0

    init(area: Area = .nowhere, stays: Bool = true, motions: Int32 = 0) {
        (self.area, self.stays, self.motions) = (area, stays, motions)
    }

    init(_ parts: some Sequence<Reach>) {
        for part in parts {
            area = area.joined(part.area)
            stays = stays && part.stays
            motions += part.motions
        }
    }
}

final class RowTable {
    let rows: [Reach]
    var isStale = false
    private var resting: [Bool]
    private var turn = 0
    private(set) var paints = 0
    private(set) var held = 0
    private var framesOut = 0

    init(_ rows: [Reach], after old: RowTable?, settled: (Int) -> Bool) {
        self.rows = rows.map { row in
            var row = row
            if !(row.area.width.isFinite && row.area.height.isFinite) { row.stays = false }
            return row
        }
        resting = rows.indices.map { old != nil && rows[$0].motions > 0 && settled($0) }
        turn = old?.turn ?? 0
    }

    func begin(turn: Int, continues: Bool, unsettle: (Int) -> Void) {
        if !continues || self.turn != turn - 1 {
            for index in resting.indices where resting[index] {
                resting[index] = false
                unsettle(index)
            }
        }
        (self.turn, held) = (turn, 0)
        paints += 1
    }

    func holds(_ index: Int, rests: () -> Bool) -> Bool {
        let motions = rows[index].motions
        guard motions > 0 else { return true }
        if !resting[index] {
            guard rests() else { return false }
            resting[index] = true
        }
        held += Int(motions)
        return true
    }

    func release(_ index: Int, unsettle: () -> Void) {
        guard resting[index] else { return }
        resting[index] = false
        unsettle()
    }

    func finish(saved: Int) { framesOut = saved * 4 < rows.count ? 32 : 0 }

    func sitsOut() -> Bool {
        guard framesOut > 0 else { return false }
        framesOut -= 1
        return framesOut > 0
    }

    func forEachHeld(_ body: (Int) -> Void) {
        for index in resting.indices where resting[index] { body(index) }
    }
}
