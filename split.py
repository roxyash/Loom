"""split.py TOOLS FOLDER [STEP...] : self cost of kept callgrind parts by owner, mean by kind of step; with STEPs the dearest functions of these"""
import sys, os, re, collections, json
from concurrent.futures import ProcessPoolExecutor
sys.path[:0] = [sys.argv[1], os.path.dirname(os.path.abspath(__file__))]
import cg
from steps import kind
folder = sys.argv[2]
RULES = [
 ("bench", r"5BenchC|BenchPictures|LoomBench|SceneStage"),
 ("layout (LoomCore)", r"^\$s8LoomCore|^\$sSo.*8LoomCore|LoomGeometry"),
 ("replay stretch", r"stage::replay|loom_replay|loom_record"),
 ("stage build", r"desktop::stage|desktop::text|desktop::media|loom_quad|loom_clip|loom_image|loom_text"),
 ("painter (Swift)", r"11LoomDesktop"),
 ("host window", r"desktop::"),
 ("wgpu", r"wgpu|naga|ash::|gpu_"),
 ("renderer", r"gpui_renderer|renderer"),
 ("gpui scene", r"gpui::scene|gpui::window|gpui::"),
 ("driver", r"^vk|lvp_|^lp_|llvmpipe|^wsi"),
]
RULES = [(n, re.compile(r)) for n, r in RULES]
def owner(name, ob):
    for n, r in RULES:
        if r.search(name): return n
    ob = ob or ""
    if "lvp" in ob or "libvulkan" in ob or "gallium" in ob: return "driver"
    return None
def one(f):
    p = cg.Profile(f"{folder}/keep-{f + 31}")
    return f, dict(p.spread(owner)), p.total
if __name__ == "__main__":
    steps = list(map(int, sys.argv[3:]))
    if steps:
        for f in steps:
            p = cg.Profile(f"{folder}/keep-{f + 31}")
            print(f"== step {f} {kind(f)} {p.total / 1e6:.3f} M")
            own = collections.Counter()
            for (name, ob), c in p.self_cost.items(): own[name] += c
            inc = collections.Counter()
            for (a, b), c in p.edges.items():
                if a != b: inc[b[0]] += c
            for name, c in own.most_common(28): print(f"  {c / 1e3:9.1f} K self  {name[:150]}")
            print("  inclusive")
            for name, c in inc.most_common(75):
                if not name.startswith("<gpui::"): print(f"  {c / 1e3:9.1f} K incl  {name[:150]}")
    else:
        groups = collections.defaultdict(collections.Counter); count = collections.Counter(); total = collections.Counter()
        with ProcessPoolExecutor(3) as pool:
            for f, s, t in pool.map(one, range(240)):
                for k in (kind(f), "all"):
                    groups[k].update(s); count[k] += 1; total[k] += t
        names = [n for n, _ in groups["all"].most_common()]
        print(f"{'':20}" + "".join(f"{k + ' ' + str(count[k]):>18}" for k in count))
        for n in names: print(f"{n:20}" + "".join(f"{groups[k][n] / count[k] / 1e6:18.3f}" for k in count))
        print(f"{'total':20}" + "".join(f"{total[k] / count[k] / 1e6:18.3f}" for k in count))
