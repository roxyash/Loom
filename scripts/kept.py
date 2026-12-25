"""kept.py DIR STEP... : numbers of calls in the plain build, by step: photos asked for, photos kept because the tile ends outside, elements in motion, painted elements, not painted ones"""
import os, re, sys
sys.path.insert(0, os.path.expanduser("~/kit/tools")); import cg
from concurrent.futures import ProcessPoolExecutor
R = {"hosted": r"PainterC6hosted____", "keepPhoto": r"SceneCarryC9keepPhoto", "endsOutside": r"PainterC11endsOutside", "shown": r"10AnimationsC5shown___7palette7reduced_AA6MovingC4look_Sb7runningt0A4Core7ElementC_AC5KnownVAC4RestVAA7PaletteVSbAA5ShownVyXEtF$",
     "drawAfresh": r"PainterC10drawAfresh33_E71665CC3FD70F6DC93A19FC6E06890ELL____6raised.*SbtF('2)?$", "box": r"PainterC3box33_", "postpone": r"SceneCarryC8postpone", "enter": r"^loom_carry_enter$", "fly": r"^loom_carry_fly$",
     "image_paint": r"^loom_image_paint$", "text_paint": r"^loom_text_paint", "quad": r"^loom_quad$", "path": r"^loom_path_begin$", "round": r"^loom_round_begin$", "clip_push": r"^loom_clip_push$", "left": r"AnimationsC4left33", "model": r"PainterC5model33"}
def one(path):
    p = cg.Profile(path); out = {}
    for k, r in R.items():
        rule = re.compile(r); out[k] = (sum(n for (a, b), n in p.calls.items() if rule.search(b[0]) and not (a[0].replace("'2", "") == b[0].replace("'2", ""))), p.inclusive(r) / 1e6)
    return out
d, steps = sys.argv[1], sys.argv[2:]
with ProcessPoolExecutor(3) as x: got = list(x.map(one, [f"{d}/keep-{int(s)+31}" for s in steps]))
print("| calls, M | " + " | ".join(steps) + " |\n|" + "---|" * (len(steps) + 1))
for k in R: print(f"| {k} | " + " | ".join(f"{g[k][0]}, {g[k][1]:.2f}" for g in got) + " |")
