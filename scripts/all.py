"""all.py FOLDER TAG... : M instructions per step, (run of 240 - run of 1) / 239, main thread, other threads, sum"""
import sys, glob, json, re
folder, *tags = sys.argv[1:]; result = {}
def totals(path):
    rows = {}
    for f in glob.glob(path + "/cg*"):
        m = re.search(r"-(\d+)$", f)
        for line in open(f, errors="replace"):
            if line.startswith(("totals:", "summary:")):
                n = int(m.group(1)) if m else 0
                rows[n] = max(rows.get(n, 0), int(line.split()[1]))
    return rows
print(f"{'':62} {'main':>8} {'others':>8} {'sum':>8}")
for tag in tags:
    long, short = totals(f"{folder}/{tag}/240"), totals(f"{folder}/{tag}/1")
    main = (long.get(1, 0) - short.get(1, 0)) / 239e6; whole = (sum(long.values()) - sum(short.values())) / 239e6
    result[tag] = {"240": long, "1": short, "main": main, "all": whole}
    print(f"{tag:62} {main:8.3f} {whole - main:8.3f} {whole:8.3f}")
old = {}
try: old = json.load(open(folder + "/all.json"))
except FileNotFoundError: pass
json.dump({**old, **result}, open(folder + "/all.json", "w"), indent=1)
