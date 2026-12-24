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

WINDOWS = sys.platform == "win32"
if WINDOWS:
    import windows

SCENES = ["media-grid-fling", "media-grid-zoom", "chat-fling-live", "search-typing", "sticker-grid-fling"]
SIDES = ["loom", "direct2d" if WINDOWS else "qt"]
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
    parser = argparse.ArgumentParser(description="Compare LoomDesktop with the Qt Quick program on Linux or the Direct2D program on Windows")
    parser.add_argument("action", choices=["cpu", "peak", "loop", "shot", "callgrind"])
    parser.add_argument("--loom", required=True, help="dist/LoomDesktop/LoomDesktop")
    parser.add_argument("--direct2d" if WINDOWS else "--qt", required=True, help="native-baseline")
    parser.add_argument("--meter", required=True, help="folder with frame_meter.json, or with frame-meter.exe on Windows")
    parser.add_argument("--data", required=True, help="folder written by SceneExporter")
    parser.add_argument("--out", required=True)
    parser.add_argument("--scenes", default=",".join(SCENES))
    parser.add_argument("--sides", default=",".join(SIDES))
    parser.add_argument("--runs", type=int, default=5)
    parser.add_argument("--no-photos", action="store_true", help="leave the main queue of LoomDesktop alone, so its photos never arrive")
    parser.add_argument("--displays", default="", help="one X display for each program of loop and peak, such as :80,:81, so that no window covers another")
    parser.add_argument("--pace", type=int, default=0, help="least milliseconds from frame to frame in the Qt program")
    parser.add_argument("--frames", type=int, default=240)
    parser.add_argument("--seconds", type=int, default=0, help="Windows: end each program of loop after this time")
    return parser.parse_args()


def command(options, side, scene, frames, report):
    if side == "loom":
        return [options.loom, "--bench", scene, "--frames", str(frames), "--json", report]
    if side == "direct2d":
        return [options.direct2d, "--scene", scene, "--data", options.data, "--frames", str(frames), "--settle", str(SETTLE)]
    return [options.qt, "--scene", scene, "--data", options.data, "--frames", str(frames), "--settle", str(SETTLE), "--pace", str(options.pace)]


def environment(options, **meter):
    if WINDOWS:
        env = dict(os.environ, **{"FRAME_METER_" + name: str(value) for name, value in meter.items()})
        if not options.no_photos:
            env["FRAME_METER_MAIN_QUEUE"] = "1"
        return env
    env = dict(os.environ, VK_INSTANCE_LAYERS="VK_LAYER_LOOM_frame_meter", VK_LAYER_PATH=options.meter, LD_PRELOAD=options.meter + "/libframe_meter.so", QT_QPA_PLATFORM="xcb")
    env.pop("WAYLAND_DISPLAY", None)
    env.update({"FRAME_METER_" + name: str(value) for name, value in meter.items()})
    if not options.no_photos:
        env["FRAME_METER_MAIN_QUEUE"] = "1"
    return env


def percentile(values, share):
    ordered = sorted(values)
    return ordered[min(len(ordered) - 1, round(share * (len(ordered) - 1)))]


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


def launch(options, side, scene, frames, report, env, log):
    call = command(options, side, scene, frames, report)
    if WINDOWS:
        env = dict(env, FRAME_METER_SIZE=scene_size(options, scene))
    if not WINDOWS:
        return subprocess.Popen(call, env=env, stdout=log, stderr=log), None
    process = subprocess.Popen([os.path.join(options.meter, "frame-meter.exe"), *call], env=env, stdout=subprocess.PIPE, stderr=log)
    pid = int(process.stdout.readline())
    handle = windows.window(pid)
    if not handle:
        process.kill()
        sys.exit(f"{side} {scene} opened no window, see {log.name}")
    print(f"{side} {scene} foreground: {windows.focus(handle)}", file=log, flush=True)
    return process, (pid, handle)


def scene_size(options, scene):
    with open(pathlib.Path(options.data) / f"{scene}.jsonl", encoding="utf-8") as file:
        return "x".join(re.search(r'"width":\s*(\d+),\s*"height":\s*(\d+)', file.read(400)).groups())


def windows_summary(meter, frames):
    marks = meter["marks"]
    main = [(b[1] - a[1]) / 1e6 for a, b in zip(marks, marks[1:])]
    drawn = [value for value in meter["frames"] if value >= 0]
    if not drawn:
        sys.exit("no frame was presented")
    memory = meter["memory"]
    return {
        "frame": sum(drawn) / len(drawn), "frameP50": percentile(drawn, 0.5), "frameP95": percentile(drawn, 0.95), "frameP99": percentile(drawn, 0.99),
        "main": sum(main) / frames, "p50": percentile(main, 0.5), "p95": percentile(main, 0.95), "p99": percentile(main, 0.99), "mainTimes": meter["mainTimesNs"] / 1e6 / frames,
        "process": (marks[-1][2] - marks[0][2]) / 1e6 / frames, "compositor": meter["compositor"]["ns"] / 1e6 / frames if meter["compositor"]["seen"] else -1,
        "presented": meter["presented"], "wall": (marks[-1][0] - marks[0][0]) / 1e6 / frames,
        "photos": meter.get("photos", 0), "photosRefused": meter.get("photosRefused", 0), "photoPaints": meter.get("photoPaints", 0),
        "peakPrivate": memory["peakPrivateBytes"] / 1048576, "private": memory["privateBytes"] / 1048576, "peakWorkingSet": memory["peakWorkingSet"] / 1048576,
        "compositorPrivate": meter["compositor"]["privateBytes"] / 1048576, "adapter": meter["adapter"], "window": meter["window"], "refresh": meter["refresh"],
        "threads": {f"{thread['name']} [{thread['origin']}] {thread['id']}" if thread["id"] != meter["pid"] else "main": thread["ns"] / 1e6 / frames for thread in meter["threads"]},
    }


def focus(process, scene, display=None):
    env = dict(os.environ, DISPLAY=display) if display else None
    while pathlib.Path(f"/proc/{process.pid}/stat").read_text().rsplit(")", 1)[1].split()[0] != "Z":
        found = subprocess.run(["xdotool", "search", "--name", scene], env=env, capture_output=True, text=True).stdout.split()
        if found and subprocess.run(["xdotool", "windowfocus", found[-1]], env=env, capture_output=True).returncode == 0:
            return
        time.sleep(0.1)


def play(options, side, scene, index):
    folder = pathlib.Path(options.out)
    path = folder / f"{scene}-{side}-{index}.meter.json"
    path.unlink(missing_ok=True)
    env = environment(options, OUT=path, FIRST=WARM_UP, COUNT=options.frames, EXIT=1)
    with open(folder / f"{scene}-{side}.log", "w") as log:
        process, _ = launch(options, side, scene, options.frames, str(folder / f"{scene}-loom-{index}.json"), env, log)
        if WINDOWS:
            status = process.wait(timeout=600)
        else:
            focus(process, scene)
            _, status, usage = os.wait4(process.pid, 0)
    if status:
        sys.exit(f"{side} {scene} ended with {status}, see {log.name}")
    if WINDOWS:
        return windows_summary(json.loads(path.read_text()), options.frames)
    return summary(json.loads(path.read_text()), options.frames, usage.ru_maxrss / 1024)


def cpu(options):
    results = {}
    for scene in options.scenes.split(","):
        runs = {side: [] for side in options.sides.split(",")}
        for index in range(options.runs):
            for side in runs:
                runs[side].append(play(options, side, scene, index))
        results[scene] = runs
        print(scene)
        names = ["process", "application", "framework", "main", "p50", "p95", "p99", "wall", "presented", "peakRSS"]
        if WINDOWS:
            names = ["frame", "frameP50", "frameP95", "frameP99", "main", "p50", "p95", "p99", "mainTimes", "process", "compositor", "wall", "presented",
                     "peakPrivate", "private", "peakWorkingSet", "compositorPrivate", "photos", "photosRefused", "photoPaints"]
            for side in runs:
                print(f"  {side} adapter {runs[side][0]['adapter']}, window {runs[side][0]['window']}, refresh {runs[side][0]['refresh']}")
        for name in names:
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
    if WINDOWS:
        report(options, results)


def report(options, results):
    rows = [("frame time, ms", "frame"), ("frame time p99, ms", "frameP99"), ("main thread CPU, ms per frame", "main"), ("main thread CPU p99, ms", "p99"),
            ("process CPU, ms per frame", "process"), ("dwm.exe CPU, ms per frame", "compositor"), ("peak private bytes, MB", "peakPrivate"), ("private bytes, MB", "private"),
            ("peak working set, MB", "peakWorkingSet"), ("dwm.exe private bytes, MB", "compositorPrivate")]
    sides = options.sides.split(",")
    lines = []
    for scene, runs in results.items():
        lines += [f"### {scene}", "", f"Adapter: {runs[sides[0]][0]['adapter']}. Median of {options.runs} runs (lowest to highest).", "",
                  "| | " + " | ".join(sides) + " |", "|---|" + "---:|" * len(sides)]
        for title, name in rows:
            cells = []
            for side in sides:
                values = [run[name] for run in runs[side]]
                cells.append(f"{statistics.median(values):.2f} ({min(values):.2f} to {max(values):.2f})")
            lines.append(f"| {title} | " + " | ".join(cells) + " |")
        lines.append("| presented frames | " + " | ".join(str(statistics.median(run["presented"] for run in runs[side])) for side in sides) + " |")
        lines.append("")
    (pathlib.Path(options.out) / "table.md").write_text("\n".join(lines))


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


def timed(options, side, scene):
    folder = pathlib.Path(options.out)
    samples = []
    with open(folder / f"{scene}-{side}-memory.log", "w") as log:
        process, (pid, _) = launch(options, side, scene, options.frames, str(folder / f"{scene}-{side}-memory.json"), environment(options), log)
        began = time.monotonic()
        while process.poll() is None and time.monotonic() - began < options.seconds:
            found = windows.memory(pid)
            if found:
                samples.append(dict(found, seconds=time.monotonic() - began))
            time.sleep(1)
        ended = process.poll()
        subprocess.run(["taskkill", "/F", "/PID", str(pid)], capture_output=True)
        process.wait()
    if ended is not None:
        print(f"{side} {scene} ended by itself with {ended} after {samples[-1]['seconds']:.0f} s")
    marks = [samples[round((len(samples) - 1) * i / 10)] for i in range(11)]
    print(f"{scene:20} {side:8} private " + " ".join(f"{mark['Private']:.0f}" for mark in marks) + f"  ({samples[-1]['seconds']:.0f} s)")
    return {"scene": scene, "side": side, "samples": samples}


def peak(options):
    results = together(options, options.frames, 0.05)
    for result in results:
        print(f"{result['scene']:20} {result['side']:5} " + " ".join(f"peak {name} {max(s.get(name, 0) for s in result['samples']):.0f}" for name in ["Rss", "Pss"]))
    (pathlib.Path(options.out) / "peak.json").write_text(json.dumps(results))


def loop(options):
    if WINDOWS:
        results = [timed(options, side, scene) for scene in options.scenes.split(",") for side in options.sides.split(",")]
        (pathlib.Path(options.out) / "loop.json").write_text(json.dumps(results))
        return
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
            stop = WARM_UP + options.frames + 10
            if WINDOWS:
                stopped = folder / "stopped"
                stopped.unlink(missing_ok=True)
                with open(folder / f"{scene}-{side}-shot.log", "w") as log:
                    process, (pid, handle) = launch(options, side, scene, options.frames, str(folder / "shot.json"), environment(options, STOP=stop, STOPPED=stopped), log)
                    began = time.monotonic()
                    while not stopped.exists():
                        if process.poll() is not None or time.monotonic() - began > 300:
                            windows.capture(handle, folder / f"{scene}-failed-{side}.png")
                            print((folder / f"{scene}-{side}-shot.log").read_text(errors="replace")[-4000:])
                            print("exit status", process.poll())
                            sys.exit(f"{side} {scene} never reached frame {stop}, see {log.name}")
                        time.sleep(0.05)
                    time.sleep(1.5)
                    windows.capture(handle, folder / f"{scene}-{options.frames}-{side}.png")
                    subprocess.run(["taskkill", "/F", "/PID", str(pid)], capture_output=True)
                    process.wait()
                continue
            process = subprocess.Popen(command(options, side, scene, options.frames, str(folder / "shot.json")), env=environment(options, STOP=stop), stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
            while pathlib.Path(f"/proc/{process.pid}/stat").read_text().rsplit(")", 1)[1].split()[0] != "T":
                time.sleep(0.05)
            time.sleep(0.2)
            with open(pathlib.Path(options.data) / f"{scene}.jsonl", encoding="utf-8") as file:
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


if __name__ == "__main__":
    options = arguments()
    if WINDOWS:
        for name in ["loom", "direct2d", "meter", "data", "out"]:
            setattr(options, name, os.path.abspath(getattr(options, name)))
    pathlib.Path(options.out).mkdir(parents=True, exist_ok=True)
    {"cpu": cpu, "peak": peak, "loop": loop, "shot": shot, "callgrind": callgrind}[options.action](options)
