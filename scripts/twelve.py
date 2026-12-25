#!/usr/bin/env python3
"""twelve.py OUT SIDE... : issue.py with two changes: a round counts only if the host took less than 1 % of the time of every play in it (rule of clean.py), and each cell says in how many rounds the condition is met.
Cell: median ms or MB, median of the ratios of one round to GTK (least to greatest), rounds at or below 1.00. Met = median at or below 1.00, compared before rounding"""
import json, pathlib, statistics as st, sys
out, *sides = sys.argv[1:]; g = "gtk-4.20"
rows = [("all threads, mean, ms", "process"), ("all threads, p99, ms", "process99"), ("main thread, mean, ms", "main"), ("peak memory, MB", "hwm")]
met = dict.fromkeys(sides, 0); seen = dict.fromkeys(sides, 0); used = []; short = []
print("| scene | condition | GTK 4.20 | " + " | ".join(sides) + " |\n|---|---|---|" + "---|" * len(sides))
for scene in ("media-grid-zoom", "media-grid-fling", "search-typing"):
    p = pathlib.Path(out) / f"cpu-{scene}.jsonl"
    if not p.exists(): continue
    turns = [json.loads(l) for l in p.read_text().splitlines()]; good = [t for t in turns if all(v["stolen"] < v["seconds"] * 10 for v in t.values())]
    used.append(f"{scene} {len(good)} of {len(turns)}")
    if not good: continue
    for title, n in rows:
        cells = []
        for s in sides:
            both = [t for t in good if s in t and g in t]
            if not both: cells.append(""); continue
            q = [t[s][n] / t[g][n] for t in both]; m = st.median(q); seen[s] += 1; met[s] += m <= 1
            if m > 1: short.append(f"{s}: {scene}, {title}: {st.median(t[s][n] - t[g][n] for t in both):+.2f} (ratio {m:.3f})")
            cells.append(f"{st.median(t[s][n] for t in both):.2f}: **{m:.2f}** ({min(q):.2f} to {max(q):.2f}), {sum(x <= 1 for x in q)} of {len(q)} {'met' if m <= 1 else '**NOT MET**'}")
        print(f"| {scene} | {title} | {st.median(t[g][n] for t in good):.2f} | " + " | ".join(cells) + " |")
print("\nMet: " + ", ".join(f"{s} {met[s]} of {seen[s]}" for s in sides) + ". Rounds used: " + ", ".join(used) + ".\n\nNot met, median of the differences of one round:"); [print("- " + x) for x in short]
