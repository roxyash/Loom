"""letters.py TOOLS FOLDER : key steps of the probe, M per step: Splits made for new letters and for letters that were cut before"""
import sys; sys.path.insert(0, sys.argv[1]); import cg, re
rows = []
for f in range(0, 240, 10):
    p = cg.Profile(f"{sys.argv[2]}/keep-{31 + f}")
    def under(owner, part):
        """cost of `part` below `owner`: share of the entries into part that come through owner, by call edges"""
        return sum(c for (a, b), c in p.edges.items() if re.search(owner, a[0]) and re.search(part, b[0]))
    rows.append((f, p.total, p.inclusive(r"10newLetters"), p.inclusive(r"11sameLetters"), p.inclusive(r"LoomClusterTextV7breaker"),
                 sum(c for (a, b), c in p.calls.items() if re.search("10newLetters", b[0])), sum(c for (a, b), c in p.calls.items() if re.search("11sameLetters", b[0]))))
print("step total new same breaker calls-new calls-same")
for r in rows: print(r[0], *(round(x / 1e6, 3) for x in r[1:5]), *r[5:])
n = len(rows); print("mean", *(round(sum(r[k] for r in rows) / n / 1e6, 3) for k in range(1, 5)), *(round(sum(r[k] for r in rows) / n, 1) for k in (5, 6)))
