#!/usr/bin/env python3
"""issue.py OUT SIDE... : the twelve conditions of the issue for each side against GTK 4.20: median of the ratios of one round (least to greatest), met = at or below 1.00"""
import json, pathlib, statistics as st, sys
out, *sides = sys.argv[1:]; rows = [("frame time, all threads, mean", "process"), ("frame time, all threads, p99", "process99"), ("main thread, mean", "main"), ("peak memory", "hwm")]
print("| scene | condition | GTK 4.20 | " + " | ".join(sides) + " |\n|---|---|---|" + "---|" * len(sides)); met = dict.fromkeys(sides, 0); seen = dict.fromkeys(sides, 0)
for scene in ("media-grid-zoom", "media-grid-fling", "search-typing"):
    turns = [json.loads(l) for l in (pathlib.Path(out) / f"cpu-{scene}.jsonl").read_text().splitlines()]
    for title, n in rows:
        cells = []
        for s in sides:
            q = [t[s][n] / t["gtk-4.20"][n] for t in turns if s in t]
            if not q: cells.append(""); continue
            m = st.median(q); seen[s] += 1; met[s] += m <= 1; cells.append(f"{st.median(t[s][n] for t in turns):.2f}: {m:.2f} ({min(q):.2f} to {max(q):.2f}) {'met' if m <= 1 else '**not met**'}{', some rounds the other way' if (m <= 1) != (max(q) <= 1) or (m > 1) != (min(q) > 1) else ''}")
        print(f"| {scene} | {title} | {st.median(t['gtk-4.20'][n] for t in turns):.2f} | " + " | ".join(cells) + " |")
print("\nMet: " + ", ".join(f"{s} {met[s]} of {seen[s]}" for s in sides) + ".")
