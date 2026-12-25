#!/usr/bin/env python3
"""weigh.py OUT RAW... : sums the raw Swift profiles of one binary (version 10) into one and makes every branch computable for swift-frontend 6.2.3, which stops where both sides of a branch never ran (0/0) or where parent - then - else is below zero.
Real counts times 2^20, plus small weights that fall by 1.7 (at most 45 times) from counter to counter of a function (parents come first), so a parent stays above the sum of two later ones. Never run functions of more than LONG counters lose their record. NAMES in the environment: file of mangled names whose record is dropped as well"""
import hashlib, os, struct, sys
out, *files = sys.argv[1:]; LONG = 24; RATIO = 1.7; SCALE = 1 << 20; total = None
for f in files:
    raw = bytearray(open(f, "rb").read()); h = struct.unpack_from("<16Q", raw); assert h[1] & 0xffffffff == 10 and h[13] == h[14] == 0
    ids, data, before, counters = h[2:6]; delta = h[10]; start = 16 * 8 + ids; at = start + data * 64 + before
    v = struct.unpack_from(f"<{counters}Q", raw, at); total = list(v) if total is None else [a + b for a, b in zip(total, v)]
drop = {int.from_bytes(hashlib.md5(n.encode()).digest()[:8], "little") for n in open(os.environ["NAMES"]).read().split()} if os.environ.get("NAMES") else set()
lost = named = seen = 0; sizes = []; new = [0] * counters
for i in range(data):
    r = start + i * 64; name, _, pointer = struct.unpack_from("<3Q", raw, r); n, = struct.unpack_from("<I", raw, r + 48)
    first = ((pointer - (delta - i * 64)) & 0xffffffffffffffff) // 8; assert first + n <= counters, (i, first, n)
    c = total[first:first + n]; seen += n; live = any(c); sizes.append((n, live))
    if name in drop or not live and n > LONG: struct.pack_into("<Q", raw, r + 8, 1); lost += 1; named += name in drop
    new[first:first + n] = [x * SCALE + int(RATIO ** min(n - 1 - k, 45)) + (n - 1 - k) for k, x in enumerate(c)]
print("functions", data, "live", sum(l for _, l in sizes), "live over 24 / 40 / 70 counters", *(sum(l and n > s for n, l in sizes) for s in (24, 40, 70)), "records dropped", lost, "by name", named, "counters", seen, "of", counters)
new = [max(1, min(x, 1 << 60)) for x in new]; struct.pack_into(f"<{counters}Q", raw, at, *new); open(out, "wb").write(raw)
