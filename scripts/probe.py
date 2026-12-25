"""probe.py PAINTER_SWIFT ANIMATIONS_SWIFT : throwaway. Every tile of the grid is drawn through a function named after its kind, callgrind reads the cost of each kind"""
import sys
p, a = sys.argv[1:]
s = open(p).read()
head = "    func draw(_ e: Element, _ look: Look, _ canvas: Canvas, _ visible: Area, raised: Bool = false) {\n        if hidesDividers"
assert s.count(head) == 1
kinds = ["BothNew", "BothKept", "LeavesKept", "LeavesNew", "ComesNew", "ComesKept", "OutsideBoth"]
s = s.replace(head, """    func draw(_ e: Element, _ look: Look, _ canvas: Canvas, _ visible: Area, raised: Bool = false) {
        guard !raised, !drawsGone, e.layoutParentKind == .list else { return drawTile(e, look, canvas, visible, raised: raised) }
        let body = { self.drawTile(e, look, canvas, visible, raised: raised) }
        switch probeKind(e, canvas, visible) {
""" + "".join(f"        case {i}: probe{k}(body)\n" for i, k in enumerate(kinds[:-1])) + f"        default: probe{kinds[-1]}(body)\n        }}\n    }}\n\n" + """    @inline(never) private func probeKind(_ e: Element, _ canvas: Canvas, _ visible: Area) -> Int {
        let now = canvas.t.area(animations.probePlace(e)).touches(visible), end = canvas.t.area(e.layerFrame).touches(visible)
        func photo(_ e: Element) -> Element? { e.kind == .image && Self.source(e).hasPrefix("photo") ? e : e.children.lazy.compactMap(photo).first }
        let isNew = photo(e).map { ($0.renderObject as? Look)?.asked != $0.layerFrame.size } ?? false
        if now, end { return isNew ? 0 : 1 }
        if now { return isNew ? 3 : 2 }
        if end { return isNew ? 4 : 5 }
        return 6
    }

""" + "    func drawTile(_ e: Element, _ look: Look, _ canvas: Canvas, _ visible: Area, raised: Bool = false) {\n        if hidesDividers")
s += "\nnonisolated(unsafe) var probed = [Int](repeating: 0, count: 8)\n" + "".join(f"@inline(never) func probe{k}(_ body: () -> Void) {{\n    probed[{i}] &+= {i + 1}\n    body()\n}}\n" for i, k in enumerate(kinds))
open(p, "w").write(s)
s = open(a).read()
head = "    func known(_ e: Element) -> Known {"
assert s.count(head) == 1
s = s.replace(head, """    func probePlace(_ e: Element) -> CGRect {
        guard let motion = motion(of: e) else { return left[ObjectIdentifier(e)]?.frame ?? e.layerFrame }
        let size = motion.size.value(at: time), middle = motion.center.value(at: time)
        return CGRect(x: middle.x - size.width / 2, y: middle.y - size.height / 2, width: size.width, height: size.height)
    }

""" + head)
open(a, "w").write(s)
