"""inside.py KEEP REGEX [MIN_K] : self cost inside the functions that match (helpers such as retain, memcpy, malloc given to their callers), and which helper costs what per owner"""
import sys, os, re, collections, subprocess
sys.path.insert(0, os.path.expanduser("~/kit/tools")); import cg
q = cg.Profile(sys.argv[1]); rule = re.compile(sys.argv[2]); low = float(sys.argv[3]) * 1e3 if len(sys.argv) > 3 else 1e5
fs = list(set(q.self_cost) | {f for e in q.edges for f in e}); names = subprocess.run(["/opt/swift/usr/bin/swift-demangle", "--simplified", "--compact"], input="\n".join(f[0] for f in fs), text=True, capture_output=True).stdout.split("\n")
n = {f: re.sub(r"'\d+$", "", x) for f, x in zip(fs, names)}
HELP = re.compile(r"^(_?swift_|swift::|bool swift|_int_|malloc|free|calloc|realloc|__mem|outlined|initializeWith|destroy|assignWith|_swift|static Hasher|Hasher|Int\._rawHash|specialized __Raw|specialized (static )?Hasher|cfree|unlink_chunk|__tls|merged outlined|type metadata|lazy proto)")
import functools
own = lambda f, o: None if HELP.search(n[f]) else n[f]
class Q: pass
s = q.spread(lambda a, b: own((a, b), None))
pick = {k: v for k, v in s.items() if rule.search(k)}
print("inside", round(sum(pick.values()) / 1e6, 2), "of", round(q.total / 1e6, 2))
calls = collections.Counter()
for (a, b), k in q.calls.items(): calls[n[b]] += k
for k, v in sorted(pick.items(), key=lambda x: -x[1]):
    if v >= low: print(f"{v/1e6:7.2f} M {calls[k]:7} calls {v/max(1,calls[k]):8.0f} each  {k[:140]}")
