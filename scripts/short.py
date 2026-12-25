#!/usr/bin/env python3
"""short.py FOLDER... : main thread mean of each side against the mean of base and again of the same round: median of the rounds per scene, then the geometric mean over all rounds of all scenes with its standard error (log ratios)"""
import json, math, pathlib, statistics as st, sys
for d in sys.argv[1:]:
    r = {}; scenes = []
    for p in sorted(pathlib.Path(d).glob("cpu-*.jsonl")):
        scenes.append(p.stem[4:])
        for l in p.read_text().splitlines():
            x = json.loads(l); b = (x["base"]["main"] + x["again"]["main"]) / 2
            for s in x: r.setdefault(s, {}).setdefault(p.stem[4:], []).append(x[s]["main"] / b)
    print(f"| {pathlib.Path(d).name} | " + " | ".join(scenes) + " | all rounds | standard error |\n|---|" + "---|" * (len(scenes) + 2))
    for s, v in sorted(r.items(), key=lambda i: st.mean(math.log(q) for w in i[1].values() for q in w)):
        a = [math.log(q) for w in v.values() for q in w]
        print(f"| {s} | " + " | ".join(f"{st.median(v[c]):.3f}" for c in scenes) + f" | {math.exp(st.mean(a)):.3f} | {st.stdev(a) / math.sqrt(len(a)):.3f} |")
