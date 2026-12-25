#!/usr/bin/env python3
"""table.py OUT KIND [--moving FOLDER] FIRST SECOND... : medians over the rounds, ratio FIRST / SECOND as the median of the ratios of one round (least to greatest)
moved50 to moved99: only the steps in which the picture of LoomDesktop changes (moving-SCENE-loom.json of turns.py), the same steps for every side"""
import json, pathlib, statistics as st, sys, math
args = sys.argv[1:]; folder = None
if "--moving" in args: i = args.index("--moving"); folder = args[i + 1]; del args[i:i + 2]
out, kind, first, *rest = args
def rank(v, s):
    o = sorted(v); return o[min(len(o) - 1, max(0, math.ceil(len(o) * s) - 1))]
names = {"main50": "main thread, median", "main": "main thread, mean", "main95": "main thread, p95", "main99": "main thread, p99", "own": "all threads but the driver's, mean", "process": "all threads, mean", "process99": "all threads, p99", "driver": "threads of the driver, mean", "hwm": "peak memory, MB"}
moved = {"moved50": "main thread, median, moving steps", "movedMean": "main thread, mean, moving steps", "moved99": "main thread, p99, moving steps"}
if kind == "memory": names = {"hwm": "peak memory, MB", "peakPss": "peak PSS, MB"}
print("| scene | value | " + first + " | " + " | ".join(f"{r} | {first} / {r}" for r in rest) + " |\n|---|---|---|" + "---|---|" * len(rest))
for p in sorted(pathlib.Path(out).glob(f"{kind}-*.jsonl")):
    scene = p.stem[len(kind) + 1:]; turns = [json.loads(l) for l in p.read_text().splitlines()]; show = dict(names)
    mask = pathlib.Path(folder) / f"moving-{scene}-loom.json" if folder else None
    if mask and mask.exists() and kind == "cpu":
        m = json.loads(mask.read_text()); show |= moved
        for t in turns:
            for v in t.values():
                x = [a for a, b in zip(v["eachMain"], m) if b]; v |= {"moved50": rank(x, .5), "movedMean": sum(x) / len(x), "moved99": rank(x, .99)}
    for n, title in show.items():
        have = [t for t in turns if first in t]; row = [f"{st.median(t[first][n] for t in have):.2f}"]
        for r in rest:
            both = [t for t in have if r in t]
            if not both: row += ["", ""]; continue
            q = [t[first][n] / t[r][n] if t[r][n] else float("nan") for t in both]
            row += [f"{st.median(t[r][n] for t in both):.2f}", f"{st.median(q):.2f} ({min(q):.2f} to {max(q):.2f})"]
        print(f"| {scene} | {title} | " + " | ".join(row) + " |")
