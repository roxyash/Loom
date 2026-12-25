"""profile.py FOLDER : share of the CPU samples between the two reads of the process clock (240 steps + 20), by owner; a sample in libc or the kernel belongs to the nearest caller that has an owner"""
import sys, gzip, re, json, collections
folder = sys.argv[1]; clock = [float(re.search(r"mono (\S+)", l).group(1)) for l in open(folder + "/snap") if l.startswith("snap clock")][-2:]
report = json.load(open(folder + "/report.json")); per = report["processMs"] / report["frames"]
DRIVER = re.compile(r"lvp|libLLVM|libgallium|libvulkan|swrast|llvmpipe"); DECODE = re.compile(r"BenchPictures")
OURS = re.compile(r"libloom_gpui|LoomDesktop")
def owner(comm, frames):
    for sym, dso in frames:
        if DRIVER.search(dso): return "driver"
        if OURS.search(dso):
            chain = " ".join(s for s, d in frames if OURS.search(d))
            return "bench photos" if DECODE.search(chain) else "ours"
        if "perf-" in dso or "anon" in dso or dso == "[unknown]" and comm.startswith("llvmpipe"): return "driver"
    return "driver" if comm.startswith("llvmpipe") else "no owner"
main = re.search(r"perf-(\d+)\.map", gzip.open(folder + "/script.gz", "rt", errors="replace").read()).group(1)
count = collections.Counter(); kernel = collections.Counter(); threads = collections.Counter(); syms = {}; tot = 0
head = None; frames = []
def close():
    global tot
    if head is None or not clock[0] <= head[1] <= clock[1]: return
    who = owner(head[0], frames); inkernel = bool(frames) and "kernel" in frames[0][1]
    tot += 1; count[who] += 1; kernel[who] += inkernel; threads["main" if head[2] == main else re.sub(r"[-:]?\d+$", "", head[0]), who] += 1
    syms.setdefault(who, collections.Counter())[(frames[0][0][:110], frames[0][1].split("/")[-1]) if frames else ("?", "?")] += 1
    for s in {s for s, d in frames if OURS.search(d)}: syms.setdefault("inclusive, our symbols", collections.Counter())[(s[:110], "")] += 1
for line in gzip.open(folder + "/script.gz", "rt", errors="replace"):
    line = line.rstrip("\n")
    if not line: close(); head = None; frames = []; continue
    m = re.match(r"\s*(.*?)\s+(\d+)\s+([\d.]+):\s*$", line)
    if m and not line.startswith("\t"): head = (m.group(1), float(m.group(3)), m.group(2)); frames = []; continue
    m = re.match(r"\s*[0-9a-f]+ (.*) \((.*)\)$", line)
    if m: frames.append((re.sub(r"\+0x[0-9a-f]+$", "", m.group(1)), m.group(2)))
close()
print(f"samples {tot}, processMs per frame of this run {per:.3f}"); print("| owner | share | ms per frame | of it in the kernel |\n|---|---|---|---|")
for k, n in count.most_common(): print(f"| {k} | {100 * n / tot:.1f}% | {per * n / tot:.3f} | {per * kernel[k] / tot:.3f} |")
print("\nby thread:", "; ".join(f"{a} / {b} {per * n / tot:.3f}" for (a, b), n in threads.most_common(14)))
for who, c in syms.items():
    print(f"\n{who}"); [print(f"  {per * n / tot:7.3f} ms  {s}  {d}") for (s, d), n in c.most_common(25)]
