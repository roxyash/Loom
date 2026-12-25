#!/usr/bin/env python3
"""groups.py STEPS FILE : main thread of a cache.sh run by owner of the function: M instructions, lines of code and of data that were not in 2 MB, per step"""
import re, collections, sys
steps, path = int(sys.argv[1]), sys.argv[2]; names = {}; fn = None; skip = False; cost = collections.defaultdict(lambda: [0, 0, 0])
def look(t):
    m = re.match(r"\((\d+)\)(?: (.*))?", t)
    if m[2]: names[m[1]] = m[2]
    return names[m[1]]
for l in open(path, errors="replace"):
    l = l.rstrip("\n")
    if l.startswith("fn="): fn = look(l[3:])
    elif l.startswith("cfn="): look(l[4:])
    elif l.startswith("calls="): skip = True
    elif l and l[0] in "0123456789+-*":
        if skip: skip = False; continue
        v = [int(x) for x in l.split()[1:]] + [0] * 9; c = cost[fn]; c[0] += v[0]; c[1] += v[6]; c[2] += v[7] + v[8]
G = [("stage and host of Loom in Rust", r"loom_gpui|^loom_"), ("GPUI renderer", r"gpui_renderer_wgpu"), ("GPUI Linux and event loop", r"gpui_platform|calloop|polling|x11"), ("wgpu", r"wgpu|ash::|naga"), ("GPUI", r"gpui"), ("glyphs", r"swash|zeno|cosmic|read_fonts|skrifa"),
     ("Swift LoomDesktop", r"11LoomDesktop|15LoomBench"), ("Swift LoomCore", r"8LoomCore|LoomGeom|LoomCoreAn"), ("Swift runtime and library", r"swift|^\$s"), ("Rust library", r"hashbrown|alloc::|core::|std::")]
total = collections.defaultdict(lambda: [0, 0, 0])
for f, v in cost.items():
    g = next((n for n, r in G if re.search(r, f)), "libc, driver, rest")
    for i in range(3): total[g][i] += v[i]
print("| owner | M instructions | code not in 2 MB | data not in 2 MB |\n|---|---|---|---|")
for g, v in sorted(total.items(), key=lambda x: -x[1][1]): print(f"| {g} | {v[0] / steps / 1e6:.3f} | {v[1] / steps:.0f} | {v[2] / steps:.0f} |")
