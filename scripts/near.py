"""label t of the picture tool is step t + 1. near.py FOLDER RUN STEP... : picture of a change step against the step before, on the same run: pixels that differ, how much, where"""
import sys, numpy as np
f, r, *steps = sys.argv[1:]
rows = {int(l.split()[0]): l.split() for l in open(f"{f}/{r}.sums")}
load = lambda t: np.fromfile(f"{f}/{r}.{t}", np.uint8).reshape(int(rows[t][4]), int(rows[t][3]), 4).astype(np.int16)
for s in map(int, steps):
    for a, b in ((s - 1, s), (s, s + 1)):
        try: d = np.abs(load(a) - load(b)).max(2)
        except FileNotFoundError: continue
        ys, xs = np.nonzero(d)
        print(f"{a:4} to {b:4}: {len(ys):8} of {d.size} pixels differ, {int((d > 8).sum()):8} by more than 8, {int((d > 40).sum()):8} by more than 40, area {(int(xs.min()), int(ys.min()), int(xs.max()), int(ys.max())) if len(ys) else None}")
