"""base.py SCENE [RUN...] : mean of 240 steps, the ten change frames (2, 26 ... 218), p99 (third largest), max, moved steps; RUN = PKG-SCENE-TAG folder in ~/r/cg"""
import json, os, sys
C = range(2, 240, 24)
def load(run):
    rows = {r["part"] - 31: r for r in json.load(open(os.path.expanduser(f"~/r/cg/{run}/frames.json")))}
    return [rows[f] for f in range(240)]
base = None
for run in sys.argv[1:]:
    s = load(run); t = [r["total"] / 1e6 for r in s]; o = sorted(t); mean = sum(t) / 240; ten = sum(t[f] for f in C) / 10
    base = base or (mean, ten)
    moved = sum("queue present" in r and not ("stage_frame" in r or "painter" in r) for r in s)
    print(f"| {run} | {mean:.3f} ({(mean / base[0] - 1) * 100:+.2f} %) | {ten:.3f} ({(ten / base[1] - 1) * 100:+.2f} %) | {o[237]:.2f} | {o[-1]:.2f} | {moved} | {' '.join(f'{t[f]:.1f}' for f in C)} |")
