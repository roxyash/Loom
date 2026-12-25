#!/usr/bin/env python3
"""misses.py STEPS FILE... : main thread of a cache.sh run, per step: instructions, misses of the first level caches and of 2 MB, by the library of the code, and the dearest functions"""
import collections, re, sys, os
steps = int(sys.argv[1])
for path in sys.argv[2:]:
    names, obs, cost, by = {}, {}, collections.defaultdict(lambda: [0] * 9), collections.defaultdict(lambda: [0] * 9); fn = ob = None; skip = False
    def look(table, text):
        m = re.match(r"\((\d+)\)(?: (.*))?", text)
        if not m: return text
        if m[2]: table[m[1]] = m[2]
        return table[m[1]]
    for line in open(path, errors="replace"):
        line = line.rstrip("\n")
        if line.startswith("ob="): ob = os.path.basename(look(obs, line[3:]))
        elif line.startswith("cob="): look(obs, line[4:])
        elif line.startswith("fn="): fn = look(names, line[3:])
        elif line.startswith("cfn="): look(names, line[4:])
        elif line.startswith("calls="): skip = True
        elif line and (line[0].isdigit() or line[0] in "+-*"):
            if skip: skip = False; continue
            v = [int(x) for x in line.split()[1:]]; v += [0] * (9 - len(v))
            for table, k in ((cost, (fn, ob)), (by, ob)):
                for i in range(9): table[k][i] += v[i]
        elif line.startswith("events:"): print(f"\n{path}\n{line}")
    # Ir Dr Dw I1mr D1mr D1mw ILmr DLmr DLmw
    row = lambda v: f"{v[0] / steps / 1e6:.3f} | {v[3] / steps:.0f} | {(v[4] + v[5]) / steps:.0f} | {v[6] / steps:.0f} | {(v[7] + v[8]) / steps:.0f}"
    whole = [sum(v[i] for v in by.values()) for i in range(9)]
    print("| code | M instructions | I1 misses | D1 misses | code not in 2 MB | data not in 2 MB |\n|---|---|---|---|---|---|\n| all | " + row(whole) + " |")
    for k, v in sorted(by.items(), key=lambda x: -x[1][0])[:9]: print(f"| {k} | {row(v)} |")
    print("dearest by misses of 2 MB")
    for k, v in sorted(cost.items(), key=lambda x: -(x[1][6] + x[1][7] + x[1][8]))[:12]: print(f"| {k[0][:90]} [{k[1]}] | {row(v)} |")
