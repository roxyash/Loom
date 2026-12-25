#!/usr/bin/env python3
"""ratio.py FOLDER... : main thread mean and median, every side against the side base: median over the rounds in ms, median of the ratios of one round (least to greatest)"""
import json, pathlib, statistics as st, sys
print("| scene | side | rounds | mean, ms | to base | median, ms | to base | all threads, ms | to base |\n|---|---|---|---|---|---|---|---|---|")
for folder in sys.argv[1:]:
    for p in sorted(pathlib.Path(folder).glob("cpu-*.jsonl")):
        t = [json.loads(l) for l in p.read_text().splitlines()]; sides = list(dict.fromkeys(s for x in t for s in x))
        for s in sides:
            h = [x for x in t if s in x and "base" in x]; row = [p.stem[4:], s, str(len(h))]
            for n in ("main", "main50", "process"):
                q = [x[s][n] / x["base"][n] for x in h]; row += [f"{st.median(x[s][n] for x in h):.3f}", f"{st.median(q):.3f} ({min(q):.3f} to {max(q):.3f})"]
            print("| " + " | ".join(row) + " |")
