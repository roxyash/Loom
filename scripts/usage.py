#!/usr/bin/env python3
"""usage.py OUT SIDE... : from rounds.py cpu, main thread per step: clock, user and system time (getrusage, tick based, so only sums count), page faults, switches. Median of the rounds"""
import json, pathlib, statistics as st, sys
out, *sides = sys.argv[1:]
print("| scene | side | thread clock, ms | user, ms | system, ms | minor faults | major faults | voluntary switches | involuntary switches |\n|---|---|---|---|---|---|---|---|---|")
for p in sorted(pathlib.Path(out).glob("cpu-*.jsonl")):
    turns = [json.loads(l) for l in p.read_text().splitlines()]
    for s in sides:
        rows = [t[s] for t in turns if s in t and "usage" in t[s]]
        if not rows: continue
        n = len(rows[0]["usage"]); mean = lambda i, r: sum(u[i] for u in r["usage"]) / n
        us, sy = (st.median(mean(i, r) / 1000 for r in rows) for i in (0, 1))
        print(f"| {p.stem[4:]} | {s} | {st.median(r['main'] for r in rows):.2f} | {us:.2f} | {sy:.2f} | " + " | ".join(f"{st.median(mean(i, r) for r in rows):.2f}" for i in (2, 3, 4, 5)) + " |")
