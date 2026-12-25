"""reap.py DIR PID : reads each finished part of the main thread as soon as the next one exists, keeps numbers, deletes files"""
import sys, os, re, glob, json, time
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__))); import cg
folder = sys.argv[1]; rows = []; part = 1
MARKS = {
 "stage_frame": r"window::stage_frame$", "layout": r"\$s8LoomCore0A13LayoutSessionC6layout2in", "painter": r"\$s11LoomDesktop7PainterC5paint_4size",
 "tick": r"\$s11LoomDesktop5BenchC4tick", "Window::draw": r"window::Window>?::draw$", "Scene::paint": r"stage::Scene>?::paint$",
 "steer": r"flight::steer", "move_scene": r"Window>?::move_scene", "present": r"window::Window>?::present$", "WgpuRenderer::draw": r"WgpuRenderer>?::draw$",
 "damage": r"FrameDamage>?::advance$", "record": r"PaintedFrame>?::record$", "acquire": r"Surface>?::get_current_texture$",
 "submit": r"Queue>?::submit", "queue present": r"Queue>?::present$", "settle": r"desktop::window::settle$", "encode": r"encode_scene$", "write instances": r"write_instances_for_scissors", "finish encoder": r"CommandEncoder>?::finish$",
}
def files(n): return glob.glob(f"{folder}/cg.{n}-*") + glob.glob(f"{folder}/cg.{n}")
def take(n):
    main = f"{folder}/cg.{n}-01"
    if os.path.exists(main):
        p = cg.Profile(main); row = {"part": n, "total": p.total}
        row["emoji self"] = sum(c for f, c in p.self_cost.items() if re.search(r"color_bitmap|swash::scale::bitmap|^<?yazi::", f[0]))
        for name, rule in MARKS.items():
            cost = p.inclusive(rule)
            if cost: row[name] = cost
        if os.environ.get("RAST") == "1":
            row["all"] = 0
            for path in files(n):
                last = [l for l in os.popen(f"tail -n 5 {path}; head -n 40 {path}") if l.startswith(("totals:", "summary:"))]
                row["all"] += int(last[0].split()[1]) if last else 0
        rows.append(row)
        if n in KEEP: os.rename(main, f"{folder}/keep-{n}")
    for f in files(n): os.remove(f) if os.path.exists(f) else None
KEEP = {31 + f for f in (range(240) if os.environ.get("KEEP") == "all" else map(int, os.environ.get("KEEP", "10,26,30,40,65,122").split(",")))}
while True:
    if files(part + 1): time.sleep(0.05); take(part); part += 1; continue
    if os.path.exists(folder + "/ended"):
        while files(part): take(part); part += 1
        break
    time.sleep(0.2)
json.dump(rows, open(folder + "/frames.json", "w"))
print("parts", len(rows))
