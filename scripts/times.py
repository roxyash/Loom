"""times.py FOLDER : median of the rounds [min to max] per mode, and the difference to the pooled off runs round by round"""
import sys, glob, json, math, os, re, statistics as st
folder = sys.argv[1]
def rank(v, p):
    v = sorted(v); return v[min(len(v) - 1, max(0, math.ceil(len(v) * p) - 1))] if v else float("nan")
def snaps(path):
    all = []
    for line in open(path):
        w = line.split()
        if w[0] == "snap": all.append({"when": w[1], **{w[i]: float(w[i + 1]) for i in range(3, len(w), 2)}, "mem": {}, "task": {}})
        elif w[0] == "mem": all[-1]["mem"][w[1][:-1]] = int(w[2])
        else:
            p = [x.strip() for x in line[5:].split("|")]; run = p[2].split(); sw = p[3].split()
            all[-1]["task"][p[0]] = (p[1], int(run[0]) / 1e6, int(sw[0]), int(sw[1]))
    return all
modes = [m for m in ("off", "zoom", "both", "off2") if os.path.isdir(f"{folder}/{m}")]; table = {}; threads = {}
for m in modes:
    table[m] = {}
    for f in sorted(glob.glob(f"{folder}/{m}/*.json")):
        r = json.load(open(f)); n = r["frames"]; s = snaps(f[:-4] + "snap"); a, b = [x for x in s if x["when"] == "clock"][-2:]; e = s[-1]
        cpu = [sum(x) for x in r["stages"]["cpuMs"]]; wall = [sum(x) for x in r["stages"]["wallMs"]]
        shown = [int(l.split()[2]) / 1000 for l in open(f[:-4] + "log", errors="replace") if re.match(r"shown \d+ \d+$", l) and 30 <= int(l.split()[1]) < 270]
        row = {"process ms/frame": r["processMs"] / n, "main ms/step": sum(cpu) / n, "main p95": rank(cpu, .95), "main p99": rank(cpu, .99), "frameMs p95": rank(r["frameMs"], .95), "frameMs p99": rank(r["frameMs"], .99),
               "stage wall p95": rank(wall, .95), "stage wall p99": rank(wall, .99), "peak MB": r["peakMegabytes"], "wall ms/frame": r["wallMs"] / n,
               "user ms/frame": (b["user"] - a["user"]) * 1000 / n, "sys ms/frame": (b["sys"] - a["sys"]) * 1000 / n, "vol switches/frame": (b["vol"] - a["vol"]) / n, "invol switches/frame": (b["invol"] - a["invol"]) / n, "minor faults/frame": (b["minflt"] - a["minflt"]) / n,
               "whole run user s": e["user"], "whole run sys s": e["sys"], "whole run vol": e["vol"], "whole run invol": e["invol"],
               "HWM MB end": e["mem"]["VmHWM"] / 1024, "RssAnon MB end": e["mem"]["RssAnon"] / 1024, "RssFile MB end": e["mem"]["RssFile"] / 1024, "RssShmem MB end": e["mem"]["RssShmem"] / 1024, "RssAnon MB step 260": b["mem"]["RssAnon"] / 1024, "RssShmem MB step 260": b["mem"]["RssShmem"] / 1024, "VmRSS MB step 260": b["mem"]["VmRSS"] / 1024, "threads": b["mem"]["Threads"]}
        if shown: row.update({"shown p50": rank(shown, .5), "shown p95": rank(shown, .95), "shown p99": rank(shown, .99), "shown frames": len(shown)})
        for k, v in row.items(): table[m].setdefault(k, []).append(v)
        groups = {}
        for t, (name, ms, vol, inv) in b["task"].items():
            o = a["task"].get(t, (0, 0, 0, 0)); name = re.sub(r"[-:]?\d+$", "", name); g = groups.setdefault(name, [0, 0, 0]); g[0] += (ms - o[1]) / n; g[1] += (vol - o[2]) / n; g[2] += 1
        for k, v in groups.items(): threads.setdefault(m, {}).setdefault(k, []).append(v)
print(folder, "rounds", {m: len(next(iter(table[m].values()))) for m in modes})
show = lambda v: f"{st.median(v):.3f} [{min(v):.3f} to {max(v):.3f}]"
print("| |" + "".join(f" {m} |" for m in modes) + "\n|---|" + "---|" * len(modes))
for k in dict.fromkeys(k for m in modes for k in table[m]): print(f"| {k} |" + "".join(f" {show(table[m][k]) if k in table[m] else ''} |" for m in modes))
print("\nCPU ms per frame by thread name (voluntary switches per frame, number of threads), median of the rounds")
for m in modes: print(f"{m:5}", "; ".join(f"{k} {st.median(x[0] for x in v):.3f} ({st.median(x[1] for x in v):.2f}, {v[0][2]})" for k, v in sorted(threads[m].items(), key=lambda i: -st.median(x[0] for x in i[1])) if st.median(x[0] for x in v) > .003))
if "off2" in table:
    print("\nRound by round: mode minus the mean of the two off runs of the same round, median [min to max]; last column off again minus off")
    mean = lambda k: [(x + y) / 2 for x, y in zip(table["off"][k], table["off2"][k])]
    for k in table["off"]:
        diff = {m: [x - y for x, y in zip(table[m][k], mean(k))] for m in ("zoom", "both") if m in table}; diff["off2 - off"] = [y - x for x, y in zip(table["off"][k], table["off2"][k])]
        print(f"| {k} | " + " | ".join(f"{m} {show(v)}" for m, v in diff.items()) + " |")
json.dump({"table": table, "threads": threads}, open(folder + "/times.json", "w"), indent=1)
