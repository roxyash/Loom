"""why.py FOLDER STEP... : what the band did in a step: rows drawn alone, replayed, recorded, surveyed"""
import sys, re
sys.path[:0] = ["/root/kit/tools"]
import cg
for f in map(int, sys.argv[2:]):
    p = cg.Profile(f"{sys.argv[1]}/keep-{f + 31}")
    def n(a, b): 
        e = [(p.calls[k], c) for k, c in p.edges.items() if re.search(a, k[0][0]) and re.search(b, k[1][0]) and not re.search(b, k[0][0])]
        return f"{sum(x for x, _ in e)} ({sum(c for _, c in e) / 1e3:.0f} K)"
    B = r"8drawBand"
    print(f, "total %.2f" % (p.total / 1e6), "| draw", n(B, r"8drawBand.*D0L_yy"), "| of them by redraw", n(r"8drawBand.*6redraw", r"8drawBand.*D0L_yy"), "| record", n(".", r"PainterC6record_"), "| paint of recorded", n(r"6record_", "drawAfresh"), "| Painter.replay", n(".", r"PainterC6replay__"),
          "| loom_replay", n(".", "^loom_replay$"), "| survey", n(".", r"C6survey_"), "| host", n(".", r"PicturesC7picture"), "| push", n(".", "^loom_image_push$"), "| drawAfresh", n(".", "10drawAfresh"))
