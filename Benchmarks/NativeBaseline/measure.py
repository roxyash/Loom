#!/usr/bin/env python3
import argparse
import concurrent.futures
import json
import os
import pathlib
import re
import signal
import statistics
import subprocess
import sys
import time

SCENES = ["media-grid-fling", "media-grid-zoom", "chat-fling-live", "chat-stream-burst", "search-typing", "sticker-grid-fling"]
SIDES = ["loom", "qt"]
INPUTS = {"search-typing": "query", "media-grid-zoom": "columns"}
WARM_UP = 30
SETTLE = 620
DRIVER = "libvulkan_lvp"


def owner(thread, pid):
    if thread["id"] == pid:
        return "main"
    if thread["origin"].startswith(DRIVER):
        return "driver"
    if thread["name"] == "Thread (pooled)" or thread["name"] == "LoomDesktop" and thread["origin"] == "LoomDesktop":
        return "pictures"
    return "other"


def arguments():
    parser = argparse.ArgumentParser(description="Compare LoomDesktop with the Qt Quick program on Linux")
    parser.add_argument("action", choices=["cpu", "input", "peak", "loop", "shot", "callgrind", "same"])
    parser.add_argument("--loom", required=True, help="dist/LoomDesktop/LoomDesktop")
    parser.add_argument("--qt", default="", help="native-baseline")
    parser.add_argument("--other", help="another LoomDesktop for same, and for cpu with --sides loom,other,qt")
    parser.add_argument("--meter", required=True, help="folder with frame_meter.json")
    parser.add_argument("--data", required=True, help="folder written by SceneExporter")
    parser.add_argument("--out", required=True)
    parser.add_argument("--scenes")
    parser.add_argument("--sides", default=",".join(SIDES))
    parser.add_argument("--runs", type=int, default=5)
    parser.add_argument("--no-photos", action="store_true", help="leave the main queue of LoomDesktop alone, so its photos never arrive")
    parser.add_argument("--displays", default="", help="one X display for each program of loop and peak, such as :80,:81, so that no window covers another")
    parser.add_argument("--pace", type=int, default=0, help="least milliseconds from frame to frame in the Qt program")
    parser.add_argument("--frames", type=int, default=240)
    parser.add_argument("--rest", type=int, default=10, help="frames between the script and a shot")
    options = parser.parse_args()
    if options.scenes is None:
        options.scenes = ",".join(scene for scene in SCENES if options.action != "loop" or scene != "chat-stream-burst")
    return options


def command(options, side, scene, frames, report):
    if side != "qt":
        return [options.loom if side == "loom" else options.other, "--bench", scene, "--frames", str(frames), "--json", report]
    return [options.qt, "--scene", scene, "--data", options.data, "--frames", str(frames), "--settle", str(SETTLE), "--pace", str(options.pace)]


def environment(options, **meter):
    env = dict(os.environ, VK_INSTANCE_LAYERS="VK_LAYER_LOOM_frame_meter", VK_LAYER_PATH=options.meter, LD_PRELOAD=options.meter + "/libframe_meter.so", QT_QPA_PLATFORM="xcb")
    env.pop("WAYLAND_DISPLAY", None)
    env.update({"FRAME_METER_" + name: str(value) for name, value in meter.items()})
    if not options.no_photos:
        env["FRAME_METER_MAIN_QUEUE"] = "1"
    return env


def percentile(values, share):
    ordered = sorted(values)
    return ordered[min(len(ordered) - 1, round(share * (len(ordered) - 1)))]


def inputs(options, scene):
    if scene not in INPUTS:
        return []
    with open(pathlib.Path(options.data) / f"{scene}.jsonl") as file:
        next(file)
        steps = [json.loads(line) for line, _ in zip(file, range(options.frames))]
    return [index for index, frame in enumerate(steps) if any(step["do"] == "set" and step["slot"] == INPUTS[scene] for step in frame)]


def delays(meter, frames):
    found = []
    for index in frames:
        began = meter["marks"][index][0]
        shown = next((time for time in meter["presents"] if time > began), None)
        if shown:
            found.append((shown - began) / 1e6)
    return found


def summary(meter, frames, peak):
    marks = meter["marks"]
    main = [(b[1] - a[1]) / 1e6 for a, b in zip(marks, marks[1:])]
    process = (marks[-1][2] - marks[0][2]) / 1e6 / frames
    groups = {}
    owners = dict.fromkeys(["main", "driver", "pictures", "other"], 0)
    for thread in meter["threads"]:
        share = thread["ns"] / 1e6 / frames
        name = f"{thread['name']} [{thread['origin']}]"
        name = "main" if thread["id"] == meter["pid"] else re.sub(r"[-:]?\d+ \[", " [", name)
        groups[name] = groups.get(name, 0) + share
        owners[owner(thread, meter["pid"])] += share
    return {
        "process": process, "application": process - owners["driver"], "framework": process - owners["driver"] - owners["pictures"], "main": sum(main) / frames,
        "p50": percentile(main, 0.5), "p95": percentile(main, 0.95), "p99": percentile(main, 0.99),
        "presented": meter["presented"], "wall": (marks[-1][0] - marks[0][0]) / 1e6 / frames, "peakRSS": peak, "threads": groups,
    }


def focus(process, scene, display=None):
    env = dict(os.environ, DISPLAY=display) if display else None
    while pathlib.Path(f"/proc/{process.pid}/stat").read_text().rsplit(")", 1)[1].split()[0] != "Z":
        found = subprocess.run(["xdotool", "search", "--name", scene], env=env, capture_output=True, text=True).stdout.split()
        if found and subprocess.run(["xdotool", "windowfocus", found[-1]], env=env, capture_output=True).returncode == 0:
            return
        time.sleep(0.1)


def play(options, side, scene, index, **meter):
    folder = pathlib.Path(options.out)
    path = folder / f"{scene}-{side}-{index}.meter.json"
    path.unlink(missing_ok=True)
    env = environment(options, OUT=path, FIRST=WARM_UP, COUNT=options.frames, EXIT=1, **meter)
    with open(folder / f"{scene}-{side}.log", "w") as log:
        process = subprocess.Popen(command(options, side, scene, options.frames, str(folder / f"{scene}-loom-{index}.json")), env=env, stdout=log, stderr=log)
        focus(process, scene)
        _, status, usage = os.wait4(process.pid, 0)
    if status:
        sys.exit(f"{side} {scene} ended with {status}, see {log.name}")
    meter = json.loads(path.read_text())
    late = delays(meter, inputs(options, scene))
    result = summary(meter, options.frames, usage.ru_maxrss / 1024)
    if late:
        result |= {"input": statistics.median(late), "inputWorst": max(late)}
    return result


def cpu(options):
    results = {}
    for scene in options.scenes.split(","):
        runs = {side: [] for side in options.sides.split(",")}
        for index in range(options.runs):
            for side in runs:
                runs[side].append(play(options, side, scene, index))
        results[scene] = runs
        print(scene)
        for name in ["process", "application", "framework", "main", "p50", "p95", "p99", "wall", "presented", "peakRSS", "input", "inputWorst"]:
            if any(name not in run for side in runs for run in runs[side]):
                continue
            cells = []
            for side in runs:
                values = [run[name] for run in runs[side]]
                cells.append(f"{side} {statistics.median(values):.2f} ({min(values):.2f} to {max(values):.2f})")
            print(f"  {name:12}" + "  ".join(cells))
        for side in runs:
            names = {name for run in runs[side] for name in run["threads"]}
            shares = {name: statistics.median(run["threads"].get(name, 0) for run in runs[side]) for name in names}
            print(f"  {side} threads " + ", ".join(f"{name} {value:.2f}" for name, value in sorted(shares.items(), key=lambda item: -item[1])[:8]))
    (pathlib.Path(options.out) / "cpu.json").write_text(json.dumps(results, indent=1))


def input_delay(options):
    for scene in [scene for scene in options.scenes.split(",") if scene in INPUTS]:
        runs = {side: [] for side in options.sides.split(",")}
        for index in range(options.runs):
            for side in runs:
                runs[side].append(play(options, side, scene, index, FINISH=1))
        for name in ["input", "inputWorst"]:
            print(f"{scene:16} {name:10}" + "  ".join(f"{side} {statistics.median(run[name] for run in runs[side]):.2f} ({min(run[name] for run in runs[side]):.2f} to {max(run[name] for run in runs[side]):.2f})" for side in runs))


def memory(pid):
    found = {}
    for line in pathlib.Path(f"/proc/{pid}/smaps_rollup").read_text().splitlines():
        for name in ["Rss", "Pss", "Pss_Anon"]:
            if line.startswith(name + ":"):
                found[name] = int(line.split()[1]) / 1024
    return found


def follow(options, side, scene, frames, interval, display):
    folder = pathlib.Path(options.out)
    env = environment(options)
    if display:
        env["DISPLAY"] = display
    samples = []
    began = time.monotonic()
    with open(folder / f"{scene}-{side}-memory.log", "w") as log:
        process = subprocess.Popen(command(options, side, scene, frames, str(folder / f"{scene}-{side}-memory.json")), env=env, stdout=log, stderr=log)
        focus(process, scene, display or None)
        while process.poll() is None:
            try:
                samples.append(dict(memory(process.pid), seconds=time.monotonic() - began))
            except (FileNotFoundError, ProcessLookupError, PermissionError):
                break
            time.sleep(interval)
    process.wait()
    if process.returncode:
        print(f"{side} {scene} ended with {process.returncode}")
    return {"scene": scene, "side": side, "frames": frames, "samples": samples}


def together(options, frames, interval):
    displays = options.displays.split(",")
    with concurrent.futures.ThreadPoolExecutor(len(displays)) as pool:
        programs = [(scene, side) for scene in options.scenes.split(",") for side in options.sides.split(",")]
        jobs = [pool.submit(follow, options, side, scene, frames, interval, displays[index % len(displays)]) for index, (scene, side) in enumerate(programs)]
        return [job.result() for job in jobs]


def peak(options):
    results = together(options, options.frames, 0.05)
    for result in results:
        print(f"{result['scene']:20} {result['side']:5} " + " ".join(f"peak {name} {max(s.get(name, 0) for s in result['samples']):.0f}" for name in ["Rss", "Pss"]))
    (pathlib.Path(options.out) / "peak.json").write_text(json.dumps(results))


def loop(options):
    results = together(options, options.frames, 1)
    for result in results:
        samples = [s for s in result["samples"] if s.get("Pss")][:-3]
        marks = [samples[round((len(samples) - 1) * i / 10)] for i in range(11)]
        print(f"{result['scene']:20} {result['side']:5} " + " ".join(f"{mark['Pss']:.0f}" for mark in marks) + f"  ({samples[-1]['seconds']:.0f} s)")
    (pathlib.Path(options.out) / "loop.json").write_text(json.dumps(results))


def shot(options):
    folder = pathlib.Path(options.out)
    for scene in options.scenes.split(","):
        for side in options.sides.split(","):
            stop = WARM_UP + options.frames + options.rest
            process = subprocess.Popen(command(options, side, scene, options.frames, str(folder / "shot.json")), env=environment(options, STOP=stop, FINISH=1), stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
            while pathlib.Path(f"/proc/{process.pid}/stat").read_text().rsplit(")", 1)[1].split()[0] != "T":
                time.sleep(0.05)
            time.sleep(0.2)
            with open(pathlib.Path(options.data) / f"{scene}.jsonl") as file:
                size = re.search(r'"width":\s*(\d+),\s*"height":\s*(\d+)', file.read(400))
            width, height = map(int, size.groups())
            left, top = ((1920 - width) // 2, (1440 - height) // 2) if side == "loom" else (0, 0)
            subprocess.run(["import", "-window", "root", "-crop", f"{width}x{height}+{left}+{top}", "+repage", str(folder / f"{scene}-{options.frames}-{side}.png")], check=True)
            process.send_signal(signal.SIGKILL)
            process.wait()


def callgrind(options):
    folder = pathlib.Path(options.out)
    for scene in options.scenes.split(","):
        for side in options.sides.split(","):
            env = environment(options, FIRST=WARM_UP, COUNT=options.frames, CALLGRIND=1, EXIT=1)
            call = ["valgrind", "--tool=callgrind", "--instr-atstart=no", "--separate-threads=yes", "--dump-line=yes", f"--callgrind-out-file={folder}/{scene}-{side}.callgrind"]
            with open(folder / f"{scene}-{side}.callgrind.log", "w") as log:
                subprocess.run(call + command(options, side, scene, options.frames, str(folder / "callgrind.json")), env=env, stdout=log, stderr=log)


def frames(options, program, scene, folder, display):
    with open(pathlib.Path(options.data) / f"{scene}.jsonl") as file:
        width, height = re.search(r'"width":\s*(\d+),\s*"height":\s*(\d+)', file.read(400)).groups()
    env = environment(options, STEP=130, FINISH=1)
    preload = env.pop("LD_PRELOAD")
    if display:
        env["DISPLAY"] = display
    folder.mkdir(parents=True, exist_ok=True)
    call = [options.meter + "/frames", width, height, str(WARM_UP + options.frames + 5), str(folder), "env", "LD_PRELOAD=" + preload, program, "--bench", scene, "--frames", str(options.frames), "--json", str(folder / "frames.json")]
    return subprocess.run(call, env=env, stdout=subprocess.PIPE, stderr=subprocess.DEVNULL, text=True, check=True).stdout.splitlines()


def same(options):
    displays = options.displays.split(",")
    for scene in options.scenes.split(","):
        with concurrent.futures.ThreadPoolExecutor(len(displays)) as pool:
            jobs = [pool.submit(frames, options, program, scene, pathlib.Path(options.out) / str(index), displays[index % len(displays)]) for index, program in enumerate([options.loom, options.other])]
            first, second = [job.result() for job in jobs]
        different = [a.split()[0] for a, b in zip(first, second) if a != b]
        print(f"{scene:20} {len(first)} frames, {len({line.split()[1] for line in first})} pictures, {len(different)} different " + " ".join(different))


options = arguments()
pathlib.Path(options.out).mkdir(parents=True, exist_ok=True)
{"cpu": cpu, "input": input_delay, "peak": peak, "loop": loop, "shot": shot, "callgrind": callgrind, "same": same}[options.action](options)
