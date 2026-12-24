#!/usr/bin/env python3
import argparse
import json
import os
import pathlib
import random
import re
import shlex
import statistics
import subprocess
import sys
import threading
import time

FRAMES, WARM_UP, SETTLE, PACE = 240, 30, 620, 9
INPUTS = {"search-typing": "query", "media-grid-zoom": "columns"}
DRIVERS = ("libvulkan_lvp", "libgallium", "libEGL_mesa", "swrast")
PROGRAMS = ("LoomDesktop", "native-baseline", "native-baseline-gtk", "ld-linux-x86-64.so.2")


def arguments():
    parser = argparse.ArgumentParser(description="Play LoomDesktop, Qt Quick and GTK 4 in turns and compare them")
    parser.add_argument("action", choices=["rounds", "moving", "growth", "table"])
    parser.add_argument("--side", action="append", default=[], metavar="NAME=COMMAND", help="loom..., qt... or gtk...; a name that ends in -basic paints Qt on the main thread")
    parser.add_argument("--scenes", required=True)
    parser.add_argument("--data", type=pathlib.Path, help="folder written by SceneExporter")
    parser.add_argument("--meter", type=pathlib.Path, help="folder with frame_meter.json")
    parser.add_argument("--out", type=pathlib.Path, required=True)
    parser.add_argument("--rounds", type=int, default=5)
    parser.add_argument("--minutes", type=float, default=11)
    parser.add_argument("--cores", help="processor list for the measured program, for example 6,7")
    options = parser.parse_args()
    options.scenes = options.scenes.split(",")
    options.sides = {name: shlex.split(command) for name, command in (side.split("=", 1) for side in options.side)}
    return options


def command(options, side, scene, frames=FRAMES):
    call = options.sides[side]
    if side.startswith("loom"):
        return [*call, "--bench", scene, "--frames", str(frames), "--json", os.devnull]
    return [*call, "--scene", scene, "--data", str(options.data), "--frames", str(frames), "--settle", str(SETTLE), *(["--pace", str(PACE)] if side.startswith("qt") else [])]


def environment(options, side, **meter):
    env = dict(os.environ, QT_QPA_PLATFORM="xcb")
    for name in ("WAYLAND_DISPLAY", "QSG_RENDER_LOOP"):
        env.pop(name, None)
    if side.endswith("-basic"):
        env["QSG_RENDER_LOOP"] = "basic"
    if side.startswith("gtk"):
        env |= {"GDK_BACKEND": "x11", "GTK_A11Y": "none", "GSK_RENDERER": os.environ.get("GSK_RENDERER", "vulkan")}
    if meter:
        folder = options.meter.resolve()
        env |= {"VK_INSTANCE_LAYERS": "VK_LAYER_LOOM_frame_meter", "VK_LAYER_PATH": str(folder), "LD_PRELOAD": str(folder / "libframe_meter.so")}
        env |= {"FRAME_METER_" + name: str(value) for name, value in meter.items()}
    return env


def windows(name="."):
    return subprocess.run(["xdotool", "search", "--onlyvisible", "--name", name], capture_output=True, text=True).stdout.split()


def focus(process, scene):
    while process.poll() is None:
        found = windows(scene)
        if found and subprocess.run(["xdotool", "windowfocus", found[-1]], capture_output=True).returncode == 0:
            return
        time.sleep(0.1)


class Watch(threading.Thread):
    def __init__(self, process, scene):
        super().__init__(daemon=True)
        self.process, self.scene, self.samples = process, scene, []

    def run(self):
        while self.process.poll() is None:
            focused = subprocess.run(["xdotool", "getwindowfocus"], capture_output=True, text=True).stdout.split()
            if (ours := windows(self.scene)) and self.process.poll() is None:
                self.samples.append(bool(focused) and focused[0] in ours)
            time.sleep(0.5)


def owner(thread, pid):
    if thread["id"] == pid:
        return "main"
    if thread["origin"].startswith(DRIVERS):
        return "driver"
    if thread["name"] in ("Thread (pooled)", "photos") or thread["name"] == "LoomDesktop" and thread["origin"] == "LoomDesktop":
        return "pictures"
    return "other"


def percentile(values, share):
    ordered = sorted(values)
    return ordered[round(share * (len(ordered) - 1))]


def inputs(options, scene):
    if scene not in INPUTS:
        return []
    with open(options.data / f"{scene}.jsonl") as file:
        next(file)
        steps = [json.loads(line) for line, _ in zip(file, range(FRAMES))]
    return [index for index, frame in enumerate(steps) if any(step["do"] == "set" and step["slot"] == INPUTS[scene] for step in frame)]


def summary(options, meter, scene):
    marks = meter["marks"]
    spent = dict.fromkeys(["main", "driver", "pictures", "other"], 0.0)
    for thread in meter["threads"]:
        spent[owner(thread, meter["pid"])] += thread["ns"] / 1e6 / FRAMES
    each = [(after[1] - before[1]) / 1e6 for before, after in zip(marks, marks[1:])]
    shown = [any(before[0] <= at < after[0] for at in meter["presents"]) for before, after in zip(marks, marks[1:])]
    waits = [(next(at for at in meter["presents"] if at > marks[index][0]) - marks[index][0]) / 1e6 for index in inputs(options, scene)]
    process = (marks[-1][2] - marks[0][2]) / 1e6 / FRAMES
    found = {"each": [round(value, 3) for value in each], "shown": shown, "main": sum(each) / FRAMES, "framework": process - spent["driver"] - spent["pictures"],
             "peak": max(meter["memory"]["before"], meter["memory"]["peak"]) / 1024, "wall": (marks[-1][0] - marks[0][0]) / 1e6 / FRAMES}
    return found | ({"input": statistics.median(waits)} if waits else {})


def play(options, side, scene):
    if windows():
        sys.exit("the display is not empty")
    path = options.out / f"{scene}-{side}.meter"
    path.unlink(missing_ok=True)
    pinned = ["taskset", "-c", options.cores] if options.cores else []
    env = environment(options, side, OUT=path.resolve(), FIRST=WARM_UP, COUNT=FRAMES, EXIT=1)
    process = subprocess.Popen([*pinned, *command(options, side, scene)], env=env, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    focus(process, scene)
    watch = Watch(process, scene)
    watch.start()
    if process.wait() or not path.exists():
        sys.exit(f"{side} {scene} ended with {process.returncode}")
    watch.join()
    found = summary(options, json.loads(path.read_text()), scene)
    path.unlink()
    return found | {"focused": sum(watch.samples), "asked": len(watch.samples), "load": os.getloadavg()[0]}


def rounds(options):
    for number in range(options.rounds):
        for scene in options.scenes:
            order = list(options.sides)
            random.Random(f"{scene} {number}").shuffle(order)
            turn = {side: play(options, side, scene) for side in order}
            with open(options.out / f"{scene}.jsonl", "a") as file:
                file.write(json.dumps(turn) + "\n")
            print(scene, number + 1, " ".join(f"{side} {turn[side]['main']:.2f}" for side in options.sides), flush=True)


def moving(options):
    for scene in options.scenes:
        with open(options.data / f"{scene}.jsonl") as file:
            size = re.search(r'"width":\s*(\d+),\s*"height":\s*(\d+)', file.read(400)).groups()
        for side in options.sides:
            env = environment(options, side, STEP=400, FINISH=1)
            preload = env.pop("LD_PRELOAD")
            if not side.startswith("loom"):
                env["FRAMES_ORIGIN"] = "1"
            call = [str(options.meter / "frames"), *size, str(WARM_UP + FRAMES + 1), str(options.out), "env", "LD_PRELOAD=" + preload, *command(options, side, scene)]
            hashes = [line.split()[1] for line in subprocess.run(call, env=env, capture_output=True, text=True).stdout.splitlines()]
            moved = [after != before for before, after in zip(hashes[WARM_UP:], hashes[WARM_UP + 1:])]
            if len(moved) != FRAMES:
                sys.exit(f"{side} {scene} showed only {len(hashes)} frames")
            (options.out / f"moving-{scene}-{side}.json").write_text(json.dumps(moved))
            print(scene, side, "".join("#" if one else "." for one in moved), sum(moved), flush=True)


def growth(options):
    for scene in options.scenes:
        for side in options.sides:
            if windows():
                sys.exit("the display is not empty")
            frames = 10**8 if side.startswith("loom") else json.loads(open(options.data / f"{scene}.jsonl").readline())["frames"]
            process = subprocess.Popen(command(options, side, scene, frames), env=environment(options, side) | {"LP_NO_RAST": "1"}, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
            focus(process, scene)
            pid, began, notes = process.pid, time.time(), []
            while pathlib.Path(os.readlink(f"/proc/{pid}/exe")).name not in PROGRAMS:
                pid = int(pathlib.Path(f"/proc/{pid}/task/{pid}/children").read_text().split()[0])
            while process.poll() is None and time.time() - began < options.minutes * 60:
                lines = pathlib.Path(f"/proc/{pid}/smaps_rollup").read_text().splitlines()
                notes.append((time.time() - began, sum(int(line.split()[1]) for line in lines if line.startswith(("Pss:", "SwapPss:"))) / 1024))
                time.sleep(5)
            process.terminate()
            process.wait()
            (options.out / f"growth-{scene}-{side}.json").write_text(json.dumps(notes))
            middle, late = (statistics.median(held for at, held in notes if low <= at / notes[-1][0] <= high) for low, high in ((0.4, 0.6), (0.8, 1)))
            print(scene, side, f"{middle:.0f} to {late:.0f} MB in {notes[-1][0] / 60:.0f} minutes", flush=True)


def table(options):
    print("| scene | value | " + " | ".join(options.sides) + " |")
    print("|---|---|" + "---|" * len(options.sides))
    for scene in options.scenes:
        turns = [json.loads(line) for line in (options.out / f"{scene}.jsonl").read_text().splitlines()]
        path = options.out / f"moving-{scene}-{next(iter(options.sides))}.json"
        mask = json.loads(path.read_text()) if path.exists() else [True] * FRAMES
        counted = [index for index in range(FRAMES) if mask[index]]
        for turn in turns:
            for found in turn.values():
                times = [found["each"][index] for index in counted]
                found |= {"p50": percentile(times, 0.5), "p99": percentile(times, 0.99), "main": sum(times) / len(times)}
        first = next(iter(options.sides))
        for name in ("p50", "p99", "framework", "main", "peak", "input"):
            if name not in turns[0][first]:
                continue
            cells = []
            for side in options.sides:
                values = [turn[side][name] for turn in turns]
                against = "" if side == first else f", {statistics.median(turn[first][name] / turn[side][name] for turn in turns):.2f}x"
                cells.append(f"{statistics.median(values):.2f} ({min(values):.2f} to {max(values):.2f}){against}")
            print(f"| {scene} | {name} | " + " | ".join(cells) + " |")


if __name__ == "__main__":
    chosen = arguments()
    chosen.out.mkdir(parents=True, exist_ok=True)
    {"rounds": rounds, "moving": moving, "growth": growth, "table": table}[chosen.action](chosen)
