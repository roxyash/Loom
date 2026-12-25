#!/usr/bin/env python3
"""within.py FOLDER SCENE SIDE EXPR [N] : time with a function anywhere in the chain (each sample once per function), ms per step over the steps i for which EXPR is true"""
import collections, glob, pickle, re, sys
folder, scene, side, expr = sys.argv[1:5]; n = int(sys.argv[5]) if len(sys.argv) > 5 else 40; want = {i for i in range(240) if eval(expr, {"i": i})}
runs = [pickle.load(open(p, "rb")) for p in glob.glob(f"{folder}/{scene}-{side}-[0-9]*.pickle")]; c = collections.Counter()
for r in runs:
    for step, w, frames in r["samples"]:
        if step in want:
            for f in {re.sub(r"\[[0-9a-f]{12,}\]", "", s) for s, _ in frames}: c[f] += w / 1e6 / len(runs) / len(want)
for f, v in c.most_common(n): print(f"{v:.3f} {f[:170]}")
