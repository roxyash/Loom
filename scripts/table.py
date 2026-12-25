#!/usr/bin/env python3
"""table.py OUT KIND FIRST SECOND... : medians over the rounds, ratio FIRST / SECOND as the median of the ratios of one round (least to greatest)"""
import json, pathlib, statistics as st, sys
out, kind, first, *rest = sys.argv[1:]
names = {"cpu": ["process", "process95", "process99", "main", "main95", "main99", "own", "driver"], "memory": ["hwm", "peakPss", "settledPss"]}[kind]
print("| scene | value | " + first + " | " + " | ".join(f"{r} | {first} / {r}" for r in rest) + " |\n|---|---|---|" + "---|---|" * len(rest))
for p in sorted(pathlib.Path(out).glob(f"{kind}-*.jsonl")):
    turns = [json.loads(l) for l in p.read_text().splitlines()]
    for n in names:
        row = [f"{st.median(t[first][n] for t in turns):.2f}"]
        for r in rest:
            have = [t for t in turns if r in t]
            if not have: row += ["", ""]; continue
            q = [t[first][n] / t[r][n] if t[r][n] else float('nan') for t in have]
            row += [f"{st.median(t[r][n] for t in have):.2f}", f"{st.median(q):.2f} ({min(q):.2f} to {max(q):.2f})"]
        print(f"| {p.stem[len(kind)+1:]} | {n} | " + " | ".join(row) + " |")
