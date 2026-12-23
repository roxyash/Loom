import LoomCore
import LoomGeometry

struct Reach {
    static let everywhere = Reach(area: .everywhere, isStill: false)
    private static let mostAnimated = 32

    var area = Area.nowhere
    var spill = 0.0
    var isStill = true
    var animated: [Element] = []

    mutating func join(_ o: Reach) {
        area = area.joined(o.area)
        spill = max(spill, o.spill)
        isStill = isStill && o.isStill && animated.count + o.animated.count <= Self.mostAnimated
        if isStill { animated += o.animated } else { animated = [] }
    }
}

final class RowTable {
    struct Row {
        let area: Area
        let painted: Area?
        let animated: [Element]
        var resting: Animations.Resting?
    }

    static let fewest = 12
    static let margin = 60.0
    fileprivate(set) var rows: [Row]

    init(_ rows: [Reach]) {
        self.rows = rows.map { row in
            let far = row.spill + Self.margin, a = row.area, isKnown = row.isStill && a.width.isFinite && a.height.isFinite
            return Row(area: a, painted: isKnown ? Area(left: a.left - far, top: a.top - far, right: a.right + far, bottom: a.bottom + far) : nil, animated: row.animated)
        }
    }
}

extension Painter {
    func rowTable(of e: Element) -> RowTable? {
        guard e.kind == .forEach, e.children.count >= fewestRows, swipes.isEmpty, e.layoutParentKind != .fits, !(stacks && e.raisesChildren) else { return nil }
        let look = look(e)
        if !e.touched, let known = look.rows { return known }
        let table = RowTable(e.children.map(outerReach))
        if !e.touched { look.rows = table }
        return table
    }

    func drawLoop(_ e: Element, _ table: RowTable, _ canvas: Canvas, _ visible: Area) {
        let pinned = pin(of: e)?.row
        for (index, child) in e.children.enumerated() where child !== pinned {
            if leaves(index, of: table, canvas, visible) { continue }
            let look = look(child)
            if !look.skipped { draw(child, look, canvas, visible) }
        }
    }

    private func leaves(_ index: Int, of table: RowTable, _ canvas: Canvas, _ visible: Area) -> Bool {
        guard let painted = table.rows[index].painted, !canvas.t.area(painted.rect).touches(visible) else { return false }
        let animated = table.rows[index].animated
        if animated.isEmpty { return true }
        unsteady &+= 1
        if hoverStays, let resting = table.rows[index].resting, animations.keep(resting) { return true }
        table.rows[index].resting = animations.resting(animated, rest)
        return table.rows[index].resting != nil
    }
}
