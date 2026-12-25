#!/usr/bin/env python3
"""more.py OUT SIDE... NATIVE : all threads without the driver's and without the scaling of the photos, and the main thread in the steps that NATIVE presents"""
import json, pathlib, statistics as st, sys
out, *sides, native = sys.argv[1:]
print("| scene | side / " + native + " | without driver and photos, mean | main thread, median, steps GTK draws | main thread, mean, the same steps | steps GTK draws |\n|---|---|---|---|---|---|")
for p in sorted(pathlib.Path(out).glob("cpu-*.jsonl")):
    turns = [json.loads(l) for l in p.read_text().splitlines()]
    for s in sides:
        a, b, c = [], [], []
        for t in turns:
            own = lambda v: v["own"] - v["photos"]; mask = t[native]["shown"]
            pick = lambda v: [x for x, m in zip(v["eachMain"], mask) if m]
            a.append((own(t[s]), own(t[native]))); b.append((st.median(pick(t[s])), st.median(pick(t[native])))); c.append((st.mean(pick(t[s])), st.mean(pick(t[native]))))
        cell = lambda q: f"{st.median(x for x, y in q):.2f} / {st.median(y for x, y in q):.2f} = {st.median(x / y for x, y in q):.2f}"
        print(f"| {p.stem[4:]} | {s} | {cell(a)} | {cell(b)} | {cell(c)} | {', '.join(sorted({str(sum(t[native]['shown'])) for t in turns}))} |")
