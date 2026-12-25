import sys, os
a, b = sys.argv[1:3]
names = [f"{i}.png" for i in range(240)]
data = lambda d, n: open(os.path.join(d, n), "rb").read() if os.path.exists(os.path.join(d, n)) else None
same = differ = missing = 0; which = []; kinds = set()
for i, n in enumerate(names):
    x, y = data(a, n), data(b, n)
    if x is None or y is None: missing += 1; which.append(f"{i}?"); continue
    kinds.add(hash(x))
    if x == y: same += 1
    else: differ += 1; which.append(str(i))
print(f"{os.path.basename(b)} against {os.path.basename(a)}: {same} equal, {differ} differ, {missing} missing, {len(kinds)} different pictures; {' '.join(which[:40])}")
