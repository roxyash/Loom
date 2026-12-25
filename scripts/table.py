"""table.py : table of ~/r/times and ~/r/times-norast, median of the rounds [smallest to largest]"""
import glob, json, os, statistics as st, math
def rank(v, p): v = sorted(v); return v[min(len(v) - 1, max(0, math.ceil(len(v) * p) - 1))] if v else float("nan")
def flat(rows): return sum(sum(r) if isinstance(r, list) else r for r in rows)
B = "LOOM_APART_TIMES_1"; ON = "LOOM_APART_1-GPUI_RENDERER_cpu-"
TAGS = [("three-" + ON + B, "on, check-thread-3"), ("thread-" + B, "off"), ("thread+-" + B, "off again"), ("thread-" + ON + B, "on"), ("thread-" + ON + "LOOM_APART_TICK_0-" + B, "on, tick 0")]
names = ["main ms", "process ms", "frame p95", "frame p99", "wallMs", "shown median", "shown p95", "shown p99", "peak MB", "shown lines"]
for base, title in (("times", "with drawing"), ("times-norast", "LP_NO_RAST=1")):
    for d in sorted(glob.glob(os.path.expanduser(f"~/r/{base}/*/"))):
        print(f"\n### {title}, {d.split('/')[-2]}\n\n| run | " + " | ".join(names) + " | n |\n|" + "---|" * (len(names) + 2))
        for tag, name in TAGS:
            rows = []
            for f in sorted(glob.glob(f"{d}{tag}/*.json")):
                r = json.load(open(f)); L = [l.split() for l in open(f[:-4] + "log", errors="replace") if l.startswith("shown ")]
                s = [int(l[2]) / 1000 for l in L if len(l) == 3 and 30 <= int(l[1]) < 270]
                rows.append([flat(r["stages"]["cpuMs"]) / r["frames"], r["processMs"] / r["frames"], rank(r["frameMs"], .95), rank(r["frameMs"], .99), r["wallMs"], st.median(s), rank(s, .95), rank(s, .99), r["peakMegabytes"], len(s)])
            if rows: print(f"| {name} | " + " | ".join(f"{st.median(c):.{0 if n in ('wallMs', 'shown lines') else 2}f} [{min(c):.{0 if n in ('wallMs', 'shown lines') else 2}f} to {max(c):.{0 if n in ('wallMs', 'shown lines') else 2}f}]" for n, c in zip(names, zip(*rows))) + f" | {len(rows)} |")
