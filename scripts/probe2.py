"""probe2.py PAINTER_SWIFT ANIMATIONS_SWIFT : throwaway, for check-wheel-26 and later. Like probe.py, but the place before the change follows the jump of the scroll anchor, a tile whose way crosses the window has a kind of its own, and starting motions is counted apart for each kind"""
import sys
p, a = sys.argv[1:]
s = open(p).read()
def put(x, y):
    global s
    assert s.count(x) == 1, (s.count(x), x); s = s.replace(x, y)
kinds = ["BothAsked", "BothSame", "LeavesKept", "ComesIn", "Crosses", "OutsideBoth"]
put("    func draw(_ e: Element, _ look: Look, _ canvas: Canvas, _ visible: Area, raised: Bool = false) {\n        if hidesDividers", """    func draw(_ e: Element, _ look: Look, _ canvas: Canvas, _ visible: Area, raised: Bool = false) {
        guard !raised, !drawsGone, e.layoutParentKind == .list else { return drawTile(e, look, canvas, visible, raised: raised) }
        let body = { self.drawTile(e, look, canvas, visible, raised: raised) }, kind = probeKind(e, canvas, visible), outer = probing
        probing = kind
        defer { probing = outer }
        switch kind {
""" + "".join(f"        case {i}: probe{k}(body)\n" for i, k in enumerate(kinds[:-1])) + f"        default: probe{kinds[-1]}(body)\n        }}\n    }}\n\n" + """    @inline(never) private func probeKind(_ e: Element, _ canvas: Canvas, _ visible: Area) -> Int {
        let now = canvas.t.area(animations.probePlace(e)), end = canvas.t.area(e.layerFrame)
        func photo(_ e: Element) -> Element? { e.kind == .image && Self.source(e).hasPrefix("photo") ? e : e.children.lazy.compactMap(photo).first }
        let isAsked = photo(e).map { ($0.renderObject as? Look)?.asked != $0.layerFrame.size } ?? false
        switch (now.touches(visible), end.touches(visible)) {
        case (true, true): return isAsked ? 0 : 1
        case (true, false): return 2
        case (false, true): return 3
        case (false, false): return (now.bottom < visible.top) != (end.bottom < visible.top) ? 4 : 5
        }
    }

    func drawTile(_ e: Element, _ look: Look, _ canvas: Canvas, _ visible: Area, raised: Bool = false) {
        if hidesDividers""")
put("    private func animated(_ e: Element, deferringWake: Bool) -> (look: Moving?, wakesUnlessCulled: Bool) {", """    private func animated(_ e: Element, deferringWake: Bool) -> (look: Moving?, wakesUnlessCulled: Bool) {
        var result: (look: Moving?, wakesUnlessCulled: Bool) = (nil, false)
        let body = { result = self.started(e, deferringWake: deferringWake) }
        switch probing {
""" + "".join(f"        case {i}: startOf{k}(body)\n" for i, k in enumerate(kinds)) + """        default: body()
        }
        return result
    }

    private func started(_ e: Element, deferringWake: Bool) -> (look: Moving?, wakesUnlessCulled: Bool) {""")
s += "\nnonisolated(unsafe) var probing = -1\nnonisolated(unsafe) var probed = [Int](repeating: 0, count: 16)\n" + "".join(f"@inline(never) func probe{k}(_ body: () -> Void) {{\n    probed[{i}] &+= {i + 1}\n    body()\n}}\n@inline(never) func startOf{k}(_ body: () -> Void) {{\n    probed[{i + 8}] &+= {i + 9}\n    body()\n}}\n" for i, k in enumerate(kinds))
open(p, "w").write(s)
s = open(a).read()
put("    func known(_ e: Element) -> Known {", """    func probePlace(_ e: Element) -> CGRect {
        let end = e.layerFrame
        guard var old = motion(of: e).map({ motion -> CGRect in
            let size = motion.size.value(at: time), middle = motion.center.value(at: time)
            return CGRect(x: middle.x - size.width / 2, y: middle.y - size.height / 2, width: size.width, height: size.height)
        }) ?? left[ObjectIdentifier(e)]?.frame else { return end }
        if scrolled.carry != .zero, !old.origin.isNear(end.origin) { old = old.offsetBy(dx: scrolled.carry.x, dy: scrolled.carry.y) }
        return old
    }

    func known(_ e: Element) -> Known {""")
open(a, "w").write(s)
