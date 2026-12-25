import sys; sys.path.insert(0,"/root/kit/tools"); import cg,re
P=[("whole step",r"AsyncApp>?::try_update"),("Painter.paint(root)",r"^\$s11LoomDesktop7PainterC5paint_4size"),("photos of the bench delivered (loom_image_push)",r"loom_image_push$|loom_image_push::"),
("Animations.shown, whole",r"^\$s11LoomDesktop10AnimationsC5shown|10AnimationsC5shown.*Tf"),("Animations.found",r"10AnimationsC5found"),("Painter.enter (parts)",r"7PainterC5enter"),("Painter.leave (parts)",r"7PainterC5leave"),
("SceneCarry, all",r"10SceneCarryC"),("loom_carry_*, all",r"^loom_carry_|::loom_carry_"),("Painter.fly / flies",r"7PainterC3fly|10AnimationsC5flies"),("areShown + isOwnShown",r"8areShown|10isOwnShown"),
("Painter.asking",r"7PainterC6asking"),("stage::end",r"stage::end$"),("loom_image_paint",r"loom_image_paint$"),("loom_quad",r"loom_quad$"),("loom_text_paint",r"loom_text_paint$"),("Stage::add / Carry::keep",r"Stage>?::add$|Carry>?::keep$"),("loom_clip_push/pop",r"loom_clip_(push|pop)$"),
("animated update (onAnimatedUpdate, leave)",r"7PainterC6follow"),("Window::draw + present",r"window::Window>?::(draw|present)$"),("media::sweep",r"media::sweep$"),("Screen.frame",r"6ScreenC5frame"),("layout",r"13LayoutSessionC6layout2in")]
for f in (74,98,122,170):
    a,b=(cg.Profile(f"/root/r/cg/{t}-media-grid-zoom-KEEP_1/keep-{f+31}") for t in ("main","fourteen")); print(f"step {f}: main {a.total/1e3:.0f} K, wheel-14 {b.total/1e3:.0f} K, difference {(b.total-a.total)/1e3:+.0f} K")
    for n,p in P:
        x,y=a.inclusive(p)/1e3,b.inclusive(p)/1e3
        if abs(y-x)>8 or n.startswith(("whole","Painter.paint")): print(f"   {n:52} {x:8.0f} {y:8.0f} {y-x:+7.0f}")
    for n,p in (("exclusivity (beginAccess, AccessSet, endAccess, TLS)",r"swift_(begin|end)Access|AccessSet|SwiftTLSContext"),("retain / release",r"swift_(retain|release)|RefCount|swift_bridgeObject|_n$"),("memcpy, memset",r"memcpy|memset|memmove"),("malloc, free",r"malloc|^_?int_free|^free$|swift_(alloc|dealloc)|cfree"),("hashing, dictionary",r"Hash|Dictionary|SipHash")):
        r=re.compile(p); x,y=(sum(c for (fn,o),c in q.self_cost.items() if r.search(fn))/1e3 for q in (a,b)); print(f"   self: {n:46} {x:8.0f} {y:8.0f} {y-x:+7.0f}")
