"""where.py LOG : sums of TRY=log over the 24 key steps and the 40 wheel steps, by place of the text"""
import re, sys, collections
S = {}
for l in open(sys.argv[1], errors="replace"):
    m = re.match(r"TEXTS (-?\d+) (.*)", l)
    if m: S.setdefault(int(m[1]), collections.Counter()).update({(p, w): int(n) for p, c, v, la, b in re.findall(r"(\w+ \w+): calls (\d+) views (\d+) layouts (\d+) bytes (\d+)", m[2]) for w, n in (("calls", c), ("views", v), ("layouts", la), ("bytes", b))})
for name, fs in (("key", range(0, 240, 10)), ("wheel", [f for f in range(240) if 41 <= f % 60 <= 51 and f % 10])):
    t = sum((S.get(f, collections.Counter()) for f in fs), collections.Counter()); n = len(list(fs)); all_ = {w: sum(v for (p, k), v in t.items() if k == w and p.endswith("new")) for w in ("layouts", "bytes")}
    print("|", name, "| calls | views | layouts | bytes of new ones | share |")
    for p in sorted({p for p, _ in t}): print(f"| {p} | " + " | ".join(f"{t[p, w] / n:.1f}" for w in ("calls", "views", "layouts", "bytes")) + (f" | {100 * t[p, 'bytes'] / max(1, all_['bytes']):.0f} %" if p.endswith("new") else " | ") + " |")
