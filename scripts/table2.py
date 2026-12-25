"""table.py DIR STEP... : cost of a painted frame of the probe build by part, M user instructions of the main thread. Each part is the inclusive cost of the functions named, entries from outside only"""
import os, re, sys
sys.path.insert(0, os.path.expanduser("~/kit/tools")); import cg
from concurrent.futures import ProcessPoolExecutor
KINDS = ["BothAsked", "BothSame", "LeavesKept", "ComesIn", "Crosses", "OutsideBoth"]
P = [("total", None), ("tick (state set)", r"\$s11LoomDesktop5BenchC4tick"), ("layout, view tree", r"\$s11LoomDesktop6ScreenC6layout33_"), ("  followed update", r"PainterC6followyy.*AnimatedUpdateVcfU1_$"),
     ("painter", r"\$s11LoomDesktop7PainterC5paint_4size"), ("  shown, aim", r"\$s11LoomDesktop10AnimationsC5shown___7palette"), ("  photo asked", r"PainterC6hosted____"), ("  endsOutside", r"PainterC11endsOutside"),
     ("  carry notes", r"SceneCarryC"), ("  probe itself", r"PainterC9probeKind"),
     ("stage: Scene::paint", r"stage::Scene>?::paint$"), ("  atlas upload", r"WgpuAtlasTextures as gpui::platform::AtlasBackend>::insert"), ("renderer", r"X11Window as gpui::platform::PlatformWindow>::draw_if_changed$")]
def one(path):
    p = cg.Profile(path); col = [p.total / 1e6 if r is None else p.inclusive(r) / 1e6 for _, r in P]; kinds = []
    for k in KINDS:
        name = re.compile(rf"\d+probe{k}yy"); hit = {f for f in p.self_cost if name.search(f[0])}
        n = sum(c for (a, b), c in p.calls.items() if b in hit); c = sum(c for (a, b), c in p.edges.items() if b in hit and a not in hit); kinds.append((n, c / 1e6))
    starts = []
    for k in KINDS:
        name = re.compile(rf"\d+startOf{k}yy"); hit = {f for f in p.self_cost if name.search(f[0])}
        starts.append((sum(c for (a, b), c in p.calls.items() if b in hit), sum(c for (a, b), c in p.edges.items() if b in hit and a not in hit) / 1e6))
    return col, kinds, starts
if __name__ == "__main__":
    d, steps = sys.argv[1], sys.argv[2:]
    with ProcessPoolExecutor(4) as x: got = list(x.map(one, [f"{d}/keep-{int(s)+31}" for s in steps]))
    print("| part | " + " | ".join(steps) + " |\n|" + "---|" * (len(steps) + 1))
    for i, (name, _) in enumerate(P): print(f"| {name} | " + " | ".join(f"{g[0][i]:.2f}" for g in got) + " |")
    for i, k in enumerate(KINDS): print(f"| tiles {k}: number, cost | " + " | ".join(f"{g[1][i][0]}, {g[1][i][1]:.2f}" for g in got) + " |")
    for i, k in enumerate(KINDS): print(f"| motions started in {k}: number, cost | " + " | ".join(f"{g[2][i][0]}, {g[2][i][1]:.2f}" for g in got) + " |")
