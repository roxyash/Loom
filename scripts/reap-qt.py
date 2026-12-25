"""reap-qt.py DIR PID : totals of every finished part and thread, keeps numbers, deletes files"""
import sys, os, re, glob, json, time
folder = sys.argv[1]; rows = []; part = 1
def files(n): return sorted(glob.glob(f"{folder}/cg.{n}-*") + glob.glob(f"{folder}/cg.{n}"))
def total(path):
    text = open(path, errors="replace").read(); m = re.search(r"^(?:summary|totals): (\d+)", text, re.M); return int(m.group(1)) if m else 0, "QSGRenderThread" in text or "QSGRenderLoop" in text
def take(n):
    row = {"part": n, "threads": {}}
    for f in files(n):
        m = re.search(r"-(\d+)$", f); cost, _ = total(f)
        if m and cost: row["threads"][m.group(1)] = cost
        os.remove(f)
    row["total"] = row["threads"].get("01", 0); rows.append(row)
while True:
    if files(part + 1): time.sleep(0.05); take(part); part += 1; continue
    if os.path.exists(folder + "/ended"):
        while files(part): take(part); part += 1
        break
    time.sleep(0.2)
json.dump(rows, open(folder + "/frames.json", "w")); print("parts", len(rows))
