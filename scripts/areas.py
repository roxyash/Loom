"""areas.py LOG : what LOOM_PRICE wrote. For each kind of draw: draws and pixels a painted frame, and how often a pixel of the window is painted.
Then what a perfect occlusion would leave: pixels of a draw that no later opaque photo or box covers. Frames of the warm-up are dropped: the last N + 20 are looked at"""
import sys, collections, numpy as np
frames, now = [], None
for line in open(sys.argv[1]):
    p = line.split()
    if p[0] == "frame": now = (float(p[3]), float(p[4]), []); frames.append(now)
    else: now[2].append((p[0], *map(float, p[1:])))
last = int(sys.argv[2]) if len(sys.argv) > 2 else 260
frames = frames[-last:]
draws, pixels, seen, hidden = (collections.Counter() for _ in range(4)); stretch = collections.Counter(); depth = np.zeros(8); overlap = 0; W = H = 0; photo_paint = 0
rows = []
for w, h, items in frames:
    W, H = int(round(w)), int(round(h)); count = np.zeros((H, W), np.uint8); top = np.zeros((H, W), bool); per = collections.Counter()
    for kind, l, t, r, b, ww, hh, opaque, extra, isHidden, placed in reversed(items):
        l, t, r, b = (int(round(v)) for v in (max(l, 0), max(t, 0), min(r, W), min(b, H)))
        if r <= l or b <= t: continue
        kind = kind + "-dropped" if isHidden and kind in ("box", "round") else kind
        area = (r - l) * (b - t); draws[kind] += 1; pixels[kind] += area; per[kind] += area
        covered = int(top[t:b, l:r].sum()); hidden[kind] += covered; seen[kind] += covered == area
        if kind == "photo": stretch["one to one" if abs(extra - ww) < 0.01 else "stretched"] += area
        if kind.endswith("-dropped"): continue
        if kind != "text" and placed: count[t:b, l:r] += 1
        if opaque and kind in ("photo", "box"): top[t:b, l:r] = True
    depth += np.bincount(np.minimum(count, 7).ravel(), minlength=8); rows.append(per["photo"] / (W * H))
n = len(frames); window = W * H
print(f"{n} painted frames, window {W} x {H} = {window / 1e6:.3f} M pixels")
print(f"{'kind':16s} {'draws':>8s} {'M pixels':>9s} {'windows':>8s} {'hidden by later opaque':>23s} {'draws wholly hidden':>20s}")
for kind, area in pixels.most_common(): print(f"{kind:16s} {draws[kind] / n:8.1f} {area / n / 1e6:9.3f} {area / n / window:8.3f} {hidden[kind] / area * 100:21.1f} % {seen[kind] / n:20.1f}")
print("photo pixels:", ", ".join(f"{k} {v / sum(stretch.values()) * 100:.1f} %" for k, v in stretch.items()))
print("pixels of the window painted 0, 1, 2 ... 7+ times (letters not counted):", " ".join(f"{v * 100:.2f} %" for v in depth / depth.sum()), f"mean {(depth * np.arange(8)).sum() / depth.sum():.3f}")
print("photo cover per frame, windows: min %.2f median %.2f max %.2f" % (min(rows), sorted(rows)[n // 2], max(rows)))
