#!/usr/bin/env python3
"""placed.py ORDER OBJECT... : how close together the functions of an ordering file lie: found, pages of 4 KB and MB from the first to the last, share in ascending order"""
import subprocess, sys
order = open(sys.argv[1]).read().split()
for p in sys.argv[2:]:
    s = {}
    for l in subprocess.run(["nm", "-S", p], capture_output=True, text=True).stdout.splitlines():
        f = l.split()
        if len(f) == 4 and f[2] in "tTwW": s[f[3]] = (int(f[0], 16), int(f[1], 16))
    a = [s[x] for x in order if x in s]; pages = {q for x, n in a for q in range(x >> 12, (x + max(n, 1) - 1 >> 12) + 1)}
    print(p.split("/pkg/")[1].split("/")[0], "found", len(a), "of", len(order), "pages", len(pages), "span MB", round((max(x for x, _ in a) - min(x for x, _ in a)) / 1e6, 1), "ascending", round(sum(b > c for c, b in zip(a, a[1:])) / len(a), 2))
