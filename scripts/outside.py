"""outside.py TREE : idea 4, a tile that starts its flight outside the window gets a motion without a look"""
import sys
def edit(p, pairs):
    s = open(sys.argv[1] + "/" + p).read()
    for a, b in pairs:
        assert s.count(a) == 1, (p, s.count(a), a); s = s.replace(a, b)
    open(sys.argv[1] + "/" + p, "w").write(s)
D="Devkit/desktop/Sources/LoomDesktop/"
edit(D+"Animations.swift", [
("            let look: KeptLook, radii: Radii, size: CGSize, blur: Double, stroke: Value", "            var look: KeptLook?\n            let radii: Radii, size: CGSize, blur: Double, stroke: Value"),
("        init(_ e: Element, _ look: KeptLook, from frame", "        init(_ e: Element, _ look: KeptLook?, from frame"),
("            if Self.isPlain(e, s) {\n", "            if look == nil || Self.isPlain(e, s) {\n"),
("            } else {\n                worn = Dress(s,", "            } else if let look {\n                worn = Dress(s,"),
("            guard let plain else { return }\n            worn = Dress(plain: plain.look.shown,", "            guard let plain, let look = plain.look else { return }\n            worn = Dress(plain: look.shown,"),
("        var isPlain: Bool { plain != nil }\n", """        var isPlain: Bool { plain != nil }

        var lacksLook: Bool { plain.map { $0.look == nil } ?? false }

        func dressed(in look: KeptLook) { plain?.look = look }
"""),
("            wear()\n            guard let dress = worn else { return out }", "            if lacksLook { dressed(in: KeptLook(model)) }\n            wear()\n            guard let dress = worn else { return out }"),
("    private func track(_ e: Element, _ look: KeptLook, from", "    private func track(_ e: Element, _ look: KeptLook?, from"),
("let motion = motion(of: e) ?? left(e, KeptLook(look)) ?? track(e, look)\n", "let motion = motion(of: e) ?? left(e, KeptLook(look)) ?? track(e, look)\n        if motion.lacksLook { motion.dressed(in: KeptLook(look)) }\n"),
("        let first = known.motion == nil ? KeptLook(model()) : nil\n", "        let first = known.motion?.lacksLook != false ? KeptLook(model()) : nil\n        if let first { known.motion?.dressed(in: first) }\n"),
("""        let lands = still || tracking, own = s.animation > 0
        let curve = curves(s).move
        if owns(e) { motion.lent = !own && (curve != nil || motion.lent && motion.running) }
        let keeps = motion.lent && !lands
""", """        let lands = still || tracking, curve = curves(s).move
        let (frame, moves, keeps, arrives) = place(e, motion, rest, curve, lands: lands, at: time, tail: tail)
"""),
("""        let center = CGPoint(x: rest.frame.midX, y: rest.frame.midY)
        let arrives = motion.arrival == paint""", """CUT        let center = CGPoint(x: rest.frame.midX, y: rest.frame.midY)
        let arrives = motion.arrival == paint"""),
("width: size.width, height: size.height) : rest.frame\n", "width: size.width, height: size.height) : rest.frame\nCUT"),
])
p=sys.argv[1]+"/"+D+"Animations.swift"; s=open(p).read()
a,mid,b=s.split("CUT"); s=a+b
fn='''    private func place(_ e: Element, _ motion: Motion, _ rest: Rest, _ curve: LoomCurve?, lands: Bool, at time: Double, tail: Double) -> (frame: CGRect, moves: Bool, keeps: Bool, arrives: Bool) {
        if owns(e) { motion.lent = e.style.animation <= 0 && (curve != nil || motion.lent && motion.running) }
        let keeps = motion.lent && !lands
'''+mid+'''        return (frame, moves, keeps, arrives)
    }

    func departs(_ e: Element, _ rest: Rest, isOutside: (CGRect) -> Bool) -> CGRect? {
        guard lag == 0, tail == 0, !left.isEmpty, let from = left[ObjectIdentifier(e)]?.frame, isOutside(from.offsetBy(dx: scrolled.carry.x, dy: scrolled.carry.y)), motion(of: e) == nil else { return nil }
        let s = e.style
        guard s.keyframes == nil, s.scrub == nil, Motion.isPlain(e, s), let curve = curves(s).move else { return nil }
        let motion = track(e, nil, from: from, Radii(s, from.size))
        motion.lent = true
        let (frame, moves, _, _) = place(e, motion, rest, curve, lands: false, at: time, tail: 0)
        guard moves, isOutside(frame) else { return nil }
        (motion.stamp, motion.played, motion.shownOpacity) = (rest.stamp, rest, Look.opacity(e))
        return frame
    }

'''
k=s.index("    func shown(_ e: Element, _ known: Known"); s=s[:k]+fn+s[k:]; open(p,"w").write(s)
edit(D+"Painter.swift", [("        let leaf = !e.hasChildren\n        let (shown, wakesUnlessCulled) = animated(e, deferringWake: leaf)\n","""        let leaf = !e.hasChildren
        if departs(e, look, canvas, visible) { return }
        let (shown, wakesUnlessCulled) = animated(e, deferringWake: leaf)
"""),
("    private func animated(_ e: Element, deferringWake: Bool)","""    private func departs(_ e: Element, _ look: Look, _ canvas: Canvas, _ visible: Area) -> Bool {
        guard isCalm, carry.isOpen, !carry.isResuming, paintsAlone, recording == nil, look.isPlain, look.clips, look.path == nil, look.children == nil, !canvas.isShifted, !isGuarded, swells.isEmpty,
              externalGlassPresses.isEmpty, !e.rightToLeft, !e.kind.isScroll, canvas.t.isEven, !reducesMotion, !isFixture, animations.onlyFlies, animations.covers(e),
              let frame = animations.departs(e, rest(of: e), isOutside: { !canvas.t.area($0).touches(visible, within: 60) }) else { return false }
        fly(if: true)
        carry.enter(canvas.t.moved(frame.origin.x.native, frame.origin.y.native).area(CGRect(origin: .zero, size: frame.size)), flying: e, by: canvas.t.a, margin: 60, cuts: true, snaps: !canvas.clips.isEmpty, isSeen: false)
        postpone(e, canvas, visible)
        leave(e, canvas, visible)
        return true
    }

    private func animated(_ e: Element, deferringWake: Bool)"""),
])
