"""count-table.py CG FIRST QT_PREFIX... : M instructions per step, all 240 steps, mean / median / p95 / p99 / max (step f = part f + 31 of LoomDesktop, f + 32 of Qt)"""
import json, math, os, statistics as st, sys
SCENES = ["media-grid-zoom", "media-grid-fling", "search-typing", "chat-fling-live", "sticker-grid-fling"]
def read(folder, name, scene):
    p = f"{folder}/{name}-{scene}/frames.json"
    if not os.path.exists(p): return None
    rows = {r["part"]: r["total"] / 1e6 for r in json.load(open(p))}; shift = 32 if name.startswith("qt") else 31
    v = [rows.get(f + shift) for f in range(240)]; return None if None in v else v
def numbers(v):
    o = sorted(v); rank = lambda s: o[math.ceil(240 * s) - 1]; return [st.mean(v), st.median(v), rank(.95), rank(.99), o[-1]]
folder, first, *rest = sys.argv[1:]
print("| scene | side | mean | median | p95 | p99 | max | mean " + first + " / side | p99 " + first + " / side |\n|---|---|---|---|---|---|---|---|---|")
for scene in SCENES:
    a = read(folder, first, scene)
    if not a: print(f"| {scene} | {first} | missing |"); continue
    a = numbers(a)
    for name in [first, *rest]:
        v = read(folder, name, scene)
        if not v: print(f"| {scene} | {name} | missing |"); continue
        n = numbers(v); print(f"| {scene} | {name} | " + " | ".join(f"{x:.2f}" for x in n) + (f" | {a[0]/n[0]:.2f} | {a[3]/n[3]:.2f} |" if name != first else " | | |"))
