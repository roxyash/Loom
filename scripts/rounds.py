#!/usr/bin/env python3
"""rounds.py KIND OUT SCENES ROUNDS CORES SIDE=COMMAND... : programs in turns, one JSON line per round in OUT/KIND-SCENE.jsonl
KIND cpu: processor time per scripted frame from the frame meter, the program ends after frame 240
KIND memory: smaps_rollup every 50 ms during the script and the 600 frames after it, plus the report of LoomDesktop itself
from verify-qt, changed for GTK: a side whose name starts with gtk is the GTK program, every other side is a LoomDesktop. The median of the main thread and the mean without the scaling of the photos are new. "stolen": ms of processor time that the host took from this machine during the play (/proc/stat)
needs NB (folder Benchmarks/NativeBaseline with out/meter and out/data) and DISPLAY"""
import json, math, os, pathlib, random, shlex, subprocess, sys, threading, time
kind, out, scenes, count, cores = sys.argv[1:6]
sides = dict(a.split("=", 1) for a in sys.argv[6:])
out = pathlib.Path(out); out.mkdir(parents=True, exist_ok=True)
base = pathlib.Path(os.environ["NB"]); meter = base / "out/meter"; data = base / "out/data"
FRAMES, FIRST = 240, 30
def rank(values, share):
    o = sorted(values); return o[min(len(o) - 1, max(0, math.ceil(len(o) * share) - 1))]
def windows(name):
    return subprocess.run(["xdotool", "search", "--onlyvisible", "--name", name], capture_output=True, text=True).stdout.split()
def command(side, scene, report):
    call = shlex.split(sides[side])
    if not side.startswith("gtk"): return [*call, "--bench", scene, "--frames", str(FRAMES), "--json", report]
    return [*call, "--scene", scene, "--data", str(data), "--frames", str(FRAMES), "--settle", "620"]
def environment(side, path, leave):
    e = dict(os.environ, GDK_BACKEND="x11", GTK_A11Y="none", VK_INSTANCE_LAYERS="VK_LAYER_LOOM_frame_meter", VK_LAYER_PATH=str(meter), LD_PRELOAD=" ".join([str(meter / "libframe_meter.so"), *os.environ.get("MORE_PRELOAD", "").split()]),
             FRAME_METER_OUT=str(path), FRAME_METER_FIRST=str(FIRST), FRAME_METER_COUNT=str(FRAMES))
    e.pop("WAYLAND_DISPLAY", None)
    if side.startswith("gtk"): e["GSK_RENDERER"] = "vulkan"
    if leave: e["FRAME_METER_EXIT"] = "1"
    return e
def pss(pid):
    try: lines = open(f"/proc/{pid}/smaps_rollup").read().splitlines()
    except OSError: return None
    return sum(int(l.split()[1]) for l in lines if l.startswith(("Pss:", "SwapPss:"))) / 1024
def stolen(): return sum(int(l.split()[8]) for l in open("/proc/stat") if l.startswith("cpu") and l[3] != " ") * 10
def play(side, scene):
    tag = f"{kind}-{scene}-{side}"; path = (out / f"{tag}.meter").resolve(); path.unlink(missing_ok=True)
    report = (out / f"{tag}.report").resolve(); report.unlink(missing_ok=True)
    assert not windows(scene), "the display is not empty"
    pinned = ["taskset", "-c", cores] if cores != "-" else []
    lost = stolen(); began = time.time(); load = os.getloadavg()[0]
    p = subprocess.Popen([*pinned, *command(side, scene, str(report) if kind == "memory" else os.devnull)], env=environment(side, path, kind == "cpu"), stdout=subprocess.DEVNULL, stderr=open(out / f"{tag}.err", "w"))
    held = asked = 0; samples = []; written = None; turn = 0
    while p.poll() is None:
        if kind == "memory":
            if written is None and path.exists(): written = time.time()
            m = pss(p.pid)
            if m: samples.append((time.time(), m))
        if turn % (10 if kind == "memory" else 1) == 0:
            w = windows(scene)
            if w:
                now = subprocess.run(["xdotool", "getwindowfocus"], capture_output=True, text=True).stdout.split(); asked += 1
                if now and now[0] in w: held += 1
                else: subprocess.run(["xdotool", "windowfocus", w[-1]], capture_output=True)
        turn += 1; time.sleep(0.05 if kind == "memory" else 0.5)
    if not path.exists(): raise SystemExit(f"{tag} ended with {p.returncode}: " + open(out / f"{tag}.err").read()[-600:])
    d = json.loads(path.read_text()); path.unlink(); k = d["marks"]; steps = list(zip(k, k[1:]))
    main = [(b[1] - a[1]) / 1e6 for a, b in steps]; whole = [(b[2] - a[2]) / 1e6 for a, b in steps]
    threads = {}
    for t in d["threads"]:
        n = "main" if t["id"] == d["pid"] else f"{t['name'].rstrip('0123456789').rstrip('-:')} [{t['origin']}]"
        threads[n] = threads.get(n, 0) + t["ns"] / 1e6 / FRAMES
    r = {"process": sum(whole) / FRAMES, "process95": rank(whole, .95), "process99": rank(whole, .99), "main": sum(main) / FRAMES, "main50": rank(main, .5), "main95": rank(main, .95), "main99": rank(main, .99),
         "driver": sum(v for n, v in threads.items() if any(s in n for s in ("libvulkan_lvp", "libgallium"))), "own": sum(whole) / FRAMES - sum(v for n, v in threads.items() if any(s in n for s in ("libvulkan_lvp", "libgallium"))), "photos": sum(t["ns"] for t in d["threads"] if t["name"] == "photos" or t["name"] == "LoomDesktop" and t["origin"] == "LoomDesktop" and t["id"] != d["pid"]) / 1e6 / FRAMES, "shown": [any(a[0] <= at < b[0] for at in d["presents"]) for a, b in steps], "presented": d["presented"], "wall": (k[-1][0] - k[0][0]) / 1e6 / FRAMES,
         "hwm": max(d["memory"]["before"], d["memory"]["peak"]) / 1024, "threads": {n: round(v, 3) for n, v in sorted(threads.items(), key=lambda x: -x[1])[:9]},
         "usage": [[b[i] - a[i] for i in range(6)] for a, b in zip(d["usage"], d["usage"][1:])], "focus": f"{held}/{asked}", "stolen": stolen() - lost, "load": load, "seconds": round(time.time() - began, 1), "eachMain": [round(v, 3) for v in main], "eachProcess": [round(v, 3) for v in whole]}
    if kind == "memory":
        after = [m for t, m in samples if written and t >= written]
        r |= {"peakPss": max(m for t, m in samples if not written or t < written), "settledPss": max(after) if after else 0, "endPss": after[-3] if len(after) > 3 else 0}
        if report.exists():
            j = json.loads(report.read_text()); r |= {"arenaTime": j["processMs"] / j["frames"], "arena95": rank(j["frameMs"], .95), "arena99": rank(j["frameMs"], .99), "arenaPeak": j["peakMegabytes"], "arenaSettled": j.get("settled"), "painted": j["painted"]}
            report.unlink()
    return r
start = int(os.environ.get("START", 0))
for number in range(start, start + int(count)):
    for scene in scenes.split(","):
        order = list(sides); random.Random(f"{scene} {number}").shuffle(order)
        turn = {s: play(s, scene) for s in order}
        with open(out / f"{kind}-{scene}.jsonl", "a") as f: f.write(json.dumps(turn) + "\n")
        print(scene, number + 1, " ".join(f"{s} {turn[s]['process']:.2f}/{turn[s]['main']:.2f}/{turn[s].get('peakPss', turn[s]['hwm']):.0f}MB focus {turn[s]['focus']} {turn[s]['seconds']}s" for s in sides), flush=True)
