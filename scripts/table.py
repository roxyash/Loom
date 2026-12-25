"""table.py CGDIR TAG... : the press, change and following frames of the five zooms, million instructions of the main thread; a change frame is step 48z+5"""
import sys, json
d = sys.argv[1]; print(f"{'':28} zoom  press1 press2 press3 change  after   next")
for tag in sys.argv[2:]:
    r = {x["part"]: x["total"] / 1e6 for x in json.load(open(f"{d}/{tag}/frames.json"))}
    s = [r[f + 31] for f in range(240)]
    print(tag, "dearest steps", ", ".join(f"{i}: {s[i]:.2f}" for i in sorted(range(240), key=lambda i: -s[i])[:8]))
    for z in range(5): print(f"{'':28} {z + 1:4}  " + " ".join(f"{s[48 * z + k]:6.2f}" for k in (2, 3, 4, 5, 6, 7)))
