"""gtkgrid.py : the zoom of the GTK program worked out again from ZoomGrid.cpp and MediaScenarios.swift: pixels painted a drawn step and which photos are asked for. Nothing is run, no GTK is needed"""
import math, numpy as np
W, H, N, gap = 1800, 1360, 2000, 2
pace, ratio = 2 * math.pi / 0.3, 0.85; length = math.log(1000) / (ratio * pace); damped = pace * math.sqrt(1 - ratio ** 2)
spring = lambda t: 1 if t >= length else 1 - math.exp(-ratio * pace * t) * (math.cos(damped * t) + ratio * pace / damped * math.sin(damped * t))
cell = lambda c: (W - gap * (c - 1)) / c
content = lambda c: ((N + c - 1) // c) * (cell(c) + gap) - gap
def place(i, c): p = cell(c) + gap; return (i % c * p, i // c * p, cell(c))
rnd = lambda v: math.floor(v + .5)
def overlap(boxes):
    m = np.zeros((H, W), np.uint8)
    for l, t, r, b in boxes: m[max(t, 0):max(b, 0), max(l, 0):max(r, 0)] += 1
    return m
cols, colsFrom, top, shift, now, began, share = 4, 4, 0., 0., 0., 0., 1; live, leaving = {}, {}; stale = True; loadedF = loadedT = flyF = flyT = 0; asked = set(); shownAt = -9
def shown(t):
    f, to = t
    if share == 1: return to
    mix = lambda a, b: a + (b - a) * share; s = max(0, mix(f[2], to[2]))
    return (mix(f[0] + f[2] / 2, to[0] + to[2] / 2) - s / 2, mix(f[1] + f[2] / 2, to[1] + to[2] / 2) - s / 2, s)
seen = lambda q: q[1] + q[2] > top and q[1] < top + H and q[0] + q[2] > 0 and q[0] < W
def move(v):
    global top, stale, shownAt
    if v != top: top, stale, shownAt = v, True, now
clamp = lambda v, a, b: max(a, min(v, b))
hist = np.zeros(8); drawn = 0; area = 0; tiles = 0; new = []
for step in range(-30, 260):
    if 0 <= step < 240:
        if step % 24 == 2:
            c = [10, 14, 10, 6, 8, 12, 8, 6][step // 24 % 8]
            if c != cols:
                first = int(top / (cell(cols) + gap)) * cols; ahead = place(first, cols)[1] - top
                for g in (live, leaving):
                    for i in g: g[i] = [shown(g[i]), None]
                flyF, flyT, colsFrom, cols = loadedF, loadedT, cols, c
                for g in (live, leaving):
                    for i in g: g[i][1] = place(i, cols)
                share, began, stale, shift = 0, now, True, 0
                if top > .5:
                    before = top; move(clamp(place(first, cols)[1] - ahead, 0, max(0, content(cols) - H))); shift = top - before
                    for g in (live, leaving):
                        for i in g: q = g[i][0]; g[i][0] = (q[0], q[1] + shift, q[2])
        if step % 120 > 60:
            s = (step % 120 - 61) % 60
            if s < 10: move(clamp(top + 90 * min(1, (s + 1) / 4), 0, max(0, content(cols) - H)))
    was = share != 1 or now - shownAt < 2; now = (step + 30) / 120
    if share != 1: share = spring(now - began)
    if not (stale or was): continue
    stale = False
    row = lambda y: max(0, int(y / (cell(cols) + gap))) * cols
    loadedF = min(row(top - H * .5), max(loadedF, row(top - H * 2.5))); loadedT = max(row(top + H * 1.5) + cols, min(loadedT, row(top + H * 3.5) + cols))
    if share == 1: leaving = {}
    leaving = {i: t for i, t in leaving.items() if seen(shown(t))}
    p = cell(cols) + gap; first = clamp(int(top / p) * cols, 0, N); last = clamp((int((top + H) / p) + 1) * cols, first, N); old = {**leaving, **live}
    def start(i):
        if share == 1 or i < flyF or i >= flyT: return place(i, cols)
        q = place(i, colsFrom); return (q[0], q[1] + shift, q[2])
    live = {i: old.pop(i) if i in old else [start(i), place(i, cols)] for i in range(first, last)}
    leaving = {i: t for i, t in old.items() if share != 1 and seen(shown(t))}
    boxes = []; fresh = 0
    for i, t in [*leaving.items(), *live.items()]:
        x, y, s = shown(t); b = tuple(rnd(v) for v in (x, y - top, x + s, y - top + s))
        if b[3] <= 0 or b[1] >= H or b[2] <= 0 or b[0] >= W: continue
        boxes.append(b)
        if i in live and (i, int(cell(cols))) not in asked: asked.add((i, int(cell(cols)))); fresh += 1; new.append((step, int(cell(cols))))
    if step < 0: continue
    m = overlap(boxes); hist += np.bincount(np.minimum(m, 7).ravel(), minlength=8); drawn += 1; area += int(m.sum()); tiles += len(boxes)
n = [s for k, s in new if k >= 0]; import collections
print(f"{drawn} drawn steps of 260, tiles {tiles / drawn:.1f}, photo pixels {area / drawn / 1e6:.3f} M = {area / drawn / W / H:.3f} windows")
print("pixels under 0, 1, 2 ... tiles:", " ".join(f"{v * 100:.2f} %" for v in hist / hist.sum()))
print(f"photos asked for from step 0 on, by (tile, side): {len(n)}, {len(n) / 240:.2f} a step, pixels {sum(s * s for s in n) / 240 / 1e6:.4f} M a step", dict(collections.Counter(n)))
