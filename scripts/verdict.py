#!/usr/bin/env python3
"""verdict.py OUT SIDE NATIVE : one row per scene and condition with the ratio and met or not met, then what is not met, largest first"""
import json, pathlib, statistics as st, sys
out, side, native = sys.argv[1:]; failed = []
conditions = [("main thread, median", "main50"), ("main thread, mean", "main"), ("main thread, p95", "main95"), ("main thread, p99", "main99"), ("all threads but the driver's, mean", "own"), ("all threads, mean", "process"), ("all threads, p99", "process99"), ("peak memory", "hwm")]
print("| scene | condition | ratio | |\n|---|---|---|---|")
for p in sorted(pathlib.Path(out).glob("cpu-*.jsonl"), key=lambda p: ["media-grid-zoom", "media-grid-fling", "search-typing"].index(p.stem[4:])):
    turns = [t for t in map(json.loads, p.read_text().splitlines()) if side in t and native in t]
    for title, n in conditions:
        q = [t[side][n] / t[native][n] for t in turns]; m = st.median(q); met = m <= 1
        if not met: failed.append((m, p.stem[4:], title))
        print(f"| {p.stem[4:]} | {title} | {m:.2f} ({min(q):.2f} to {max(q):.2f}) | {'met' if met else 'not met'} |")
print("\nNot met, largest ratio first: " + ", ".join(f"{s} {t} {m:.2f}" for m, s, t in sorted(failed, reverse=True)) + ".")
