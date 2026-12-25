#!/usr/bin/env python3
"""clean.py OUT BASE SIDE... : main thread mean of each side and its ratio to BASE and to GTK, only rounds in which the host took less than 1 % of the time of every play"""
import json, pathlib, statistics as st, sys
out, base, *sides = sys.argv[1:]
print("| scene | rounds used | side | main thread mean, ms | / " + base + " | / GTK 4.20 |\n|---|---|---|---|---|---|")
for p in sorted(pathlib.Path(out).glob("cpu-*.jsonl")):
    turns = [json.loads(l) for l in p.read_text().splitlines()]; good = [t for t in turns if all(v["stolen"] < v["seconds"] * 10 for v in t.values())]
    for s in [base, *sides, "gtk-4.20"]:
        c = lambda b: (lambda q: f"{st.median(q):.3f} ({min(q):.2f} to {max(q):.2f})")([t[s]["main"] / t[b]["main"] for t in good])
        print(f"| {p.stem[4:]} | {len(good)} of {len(turns)} | {s} | {st.median(t[s]['main'] for t in good):.3f} | {c(base)} | {c('gtk-4.20')} |" if good else f"| {p.stem[4:]} | 0 of {len(turns)} | {s} | | | |")
