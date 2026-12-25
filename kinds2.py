"""kinds2.py FRAMES.json... : like kinds.py, and the same without GPUI Window::draw and the renderer (what stays on the main thread with the second thread)"""
import json, statistics as st, sys
def kind(f): return "key" if f % 10 == 0 else "wheel" if 41 <= f % 60 <= 51 else "after" if f % 60 >= 52 else "other"
names = ["key", "wheel", "after", "other"]
print("| run | what | mean 240 | against first | key 24 | wheel 40 | after 32 | others 144 | p99 | max |\n|" + "---|" * 10)
base = {}
for path in sys.argv[1:]:
    rows = {r["part"]: r for r in json.load(open(path))}
    if any(f + 31 not in rows for f in range(240)): print("| missing parts", path); continue
    for what, cost in (("all", lambda r: r["total"]), ("ours", lambda r: r["total"] - r.get("Window::draw", 0) - r.get("WgpuRenderer::draw", 0)), ("painter", lambda r: r.get("painter", 0)), ("layout", lambda r: r.get("layout", 0))):
        t = [cost(rows[f + 31]) / 1e6 for f in range(240)]; o = sorted(t); mean = st.mean(t); b = base.setdefault(what, mean)
        by = [st.mean(x for f, x in enumerate(t) if kind(f) == k) for k in names]
        print(f"| {path.split('/')[-2]} | {what} | {mean:.3f} | {mean - b:+.3f} ({100 * (mean / b - 1):+.2f} %) | " + " | ".join(f"{x:.2f}" for x in by) + f" | {o[237]:.2f} | {o[-1]:.2f} |")
