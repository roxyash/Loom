"""times.py FOLDER TAG... : per run, median of the rounds and [min to max]; processMs / frames, main thread = sum of stages.cpuMs / frames, frameMs and shown p95 p99, peakMegabytes"""
import sys, glob, json, math, statistics as st
folder, *tags = sys.argv[1:]
def rank(v, p):
    v = sorted(v); return v[min(len(v) - 1, max(0, math.ceil(len(v) * p) - 1))] if v else float("nan")
def flat(rows): return sum(sum(r) if isinstance(r, list) else r for r in rows)
names = ["process ms", "main ms", "frame p95", "frame p99", "shown p95", "shown p99", "peak MB"]
print(folder.split("/")[-2], folder.split("/")[-1]); print(f"{'':50}" + "".join(f"{n:>26}" for n in names))
for tag in tags:
    rows = []
    for f in sorted(glob.glob(f"{folder}/{tag}/*.json")):
        r = json.load(open(f)); shown = [int(l.split()[2]) / 1000 for l in open(f[:-4] + "log", errors="replace") if l.startswith("shown ") and len(l.split()) == 3 and 30 <= int(l.split()[1]) < 270]
        rows.append([r["processMs"] / r["frames"], flat(r["stages"]["cpuMs"]) / r["frames"], rank(r["frameMs"], .95), rank(r["frameMs"], .99), rank(shown, .95), rank(shown, .99), r["peakMegabytes"]])
    print(f"{tag:50}" + "".join(f"{st.median(c):9.3f} [{min(c):.3f} to {max(c):.3f}]".rjust(26) for c in zip(*rows)), len(rows), "runs")
