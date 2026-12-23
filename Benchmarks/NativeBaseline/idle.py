#!/usr/bin/env python3
import argparse
import json
import os
import pathlib
import shutil
import subprocess
import time

parser = argparse.ArgumentParser(description="Footprint before, during and after the chat scene, with the same steps on both sides")
parser.add_argument("--dist", required=True, help="dist/LoomDesktop")
parser.add_argument("--scenes", required=True, help="Benchmarks/LoomLayoutBench/Scenes/Scenarios")
parser.add_argument("--qt", required=True)
parser.add_argument("--data", required=True)
parser.add_argument("--out", required=True)
parser.add_argument("--rounds", type=int, default=5)
parser.add_argument("--wait", type=float, default=4)
options = parser.parse_args()
folder = pathlib.Path(options.out)
folder.mkdir(parents=True, exist_ok=True)


def loom():
    copy = folder / "LoomDesktop"
    shutil.rmtree(copy, ignore_errors=True)
    shutil.copytree(options.dist, copy)
    demo = copy / "demo"
    shutil.copy(pathlib.Path(options.scenes) / "chat-fling-live.loom", demo / "welcome.loom")
    shutil.copy(pathlib.Path(options.scenes) / "kit.loom", demo / "kit.loom")
    with open(pathlib.Path(options.data) / "chat-fling-live.jsonl") as file:
        state = json.loads(file.readline())["state"]
    (demo / "welcome.mock.json").write_text(json.dumps({"state": state}))
    (demo / "desktop.json").write_text(json.dumps({"home": {"width": 960, "height": 1360}, "welcome": {"width": 960, "height": 1360}}))
    media = copy / "media"
    media.mkdir()
    names = {}
    pictures = pathlib.Path(options.data) / "pictures"
    for number in range(48):
        subprocess.run(["convert", "-size", "512x512", "-depth", "8", f"rgba:{pictures}/photo-{number}.rgba", str(media / f"photo-{number}.png")], check=True)
    for number in range(4000):
        names[f"photo:{number}"] = f"photo-{number % 48}.png"
    (media / "media.json").write_text(json.dumps(names))
    return [str(copy / "LoomDesktop")]


def footprint(pid):
    text = pathlib.Path(f"/proc/{pid}/smaps_rollup").read_text()
    return {line.split(":")[0]: int(line.split()[1]) / 1024 for line in text.splitlines() if line.startswith(("Rss", "Pss:", "Private_Dirty"))}


def play(side, call, click, middle):
    environment = dict(os.environ, QT_QPA_PLATFORM="xcb")
    environment.pop("WAYLAND_DISPLAY", None)
    log = open(folder / f"{side}.log", "w")
    process = subprocess.Popen(call, env=environment, stdout=log, stderr=log)
    found = []

    def note(name):
        time.sleep(options.wait)
        found.append(dict(footprint(process.pid), step=name))
        subprocess.run(["import", "-window", "root", str(folder / f"{side}-{name}.png")], check=True)
        print(side, name, " ".join(f"{key} {value:.1f}" for key, value in found[-1].items() if key != "step"), flush=True)

    note("start")
    for number in range(1, options.rounds + 1):
        subprocess.run(["xdotool", "mousemove", *map(str, click), "click", "1"], check=True)
        time.sleep(1)
        subprocess.run(["xdotool", "mousemove", *map(str, middle)], check=True)
        for _ in range(3):
            subprocess.run(["xdotool", "click", "--repeat", "20", "--delay", "20", "4"], check=True)
            subprocess.run(["xdotool", "click", "--repeat", "20", "--delay", "20", "5"], check=True)
        note(f"open-{number}")
        subprocess.run(["xdotool", "key", "Escape"], check=True)
        note(f"closed-{number}")
    process.terminate()
    process.wait()
    return found


results = {
    "loom": play("loom", loom(), (700, 153), (960, 720)),
    "qt": play("qt", [options.qt, "--home", "--data", options.data], (150, 90), (480, 680)),
}
(folder / "idle.json").write_text(json.dumps(results, indent=1))
