import sys, numpy as np
from PIL import Image
for n in sys.argv[1:]:
    a, b = (np.asarray(Image.open(f"/tmp/sw/{n}-{k}.png").convert("RGB")).astype(int) for k in ("carried", "painted")); d = np.abs(a - b).max(2); y, x = np.nonzero(d)
    print(n, a.shape, len(y), "max", d.max(), "x", x.min(), x.max(), "y", y.min(), y.max(), "rows", sorted(set((y // 10 * 10).tolist()))[:40])
    Image.fromarray(np.concatenate([a, b, np.stack([np.minimum(255, d * 4)] * 3, 2)], 1).astype("uint8")).save(f"/tmp/sw/{n.replace(' ', '')}-diff.png")
