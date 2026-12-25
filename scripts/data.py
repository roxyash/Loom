#!/usr/bin/env python3
"""data.py STEPS FILE : main thread of a cache.sh run, lines of data per step that were not in 2 MB: by function itself, and for memcpy, memmove, memset, malloc, free, retain and release by the caller"""
import collections, os, re, sys
steps, path = int(sys.argv[1]), sys.argv[2]; names = {}; own = collections.Counter(); by = collections.defaultdict(collections.Counter); fn = to = None; skip = False
def look(t):
    m = re.match(r"\((\d+)\)(?: (.*))?", t)
    if m[2]: names[m[1]] = m[2]
    return names[m[1]]
for l in open(path, errors="replace"):
    l = l.rstrip("\n")
    if l.startswith("fn="): fn = look(l[3:])
    elif l.startswith("cfn="): to = look(l[4:])
    elif l.startswith("calls="): skip = True
    elif l and l[0] in "0123456789+-*":
        v = [int(x) for x in l.split()[1:]] + [0] * 9; d = v[7] + v[8]
        if skip: skip = False; by[to][fn] += d
        else: own[fn] += d
total = sum(own.values()); print("all", round(total / steps))
for f, n in own.most_common(45): print(f"{n / steps:7.0f} {f[:200]}")
for f in own:
    if re.search(rf"^(_*mem(cpy|move|set|cmp)|swift_(retain|release)$|malloc$|free$|_int_)|{os.environ.get("EXTRA", "^$")}", f) and sum(by[f].values()) / steps > 60:
        print("== callers of", f)
        for c, n in by[f].most_common(9): print(f"{n / steps:7.0f} {c[:200]}")
