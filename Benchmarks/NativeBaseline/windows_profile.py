#!/usr/bin/env python3
import argparse
import collections
import json
import os
import pathlib
import re
import subprocess

import measure

INTERVAL = 1221
TOOL = r"C:\Program Files (x86)\Windows Kits\10\Windows Performance Toolkit\xperf.exe"
SAMPLE = re.compile(r"^\s*SampledProfile,\s*(\d+),\s*(.+?) \(\s*(-?\d+)\),\s*(\d+),")
MARKER = re.compile(r"^\s*T-Start,\s*(\d+),\s*.+? \(\s*(-?\d+)\),\s*(\d+),")
PLACE = re.compile(r",\s*([^,!<>]+?)!")


def arguments():
    parser = argparse.ArgumentParser(description="Sample both programs with xperf during the measured frames")
    parser.add_argument("--loom", required=True)
    parser.add_argument("--direct2d", required=True)
    parser.add_argument("--meter", required=True)
    parser.add_argument("--data", required=True)
    parser.add_argument("--symbols", required=True, help="folders with the PDB files of both programs, separated by ;")
    parser.add_argument("--out", required=True)
    parser.add_argument("--scenes", default=",".join(measure.SCENES))
    parser.add_argument("--runs", type=int, default=3)
    parser.add_argument("--frames", type=int, default=240)
    options = parser.parse_args()
    for name in ["loom", "direct2d", "meter", "data", "out"]:
        setattr(options, name, os.path.abspath(getattr(options, name)))
    options.no_photos = False
    return options


def xperf(*call, **env):
    subprocess.run([TOOL, *call], check=True, env=dict(os.environ, **env))


def record(options, side, scene, folder, run):
    report = folder / f"{scene}-{side}-{run}.meter.json"
    trace = folder / f"{scene}-{side}-{run}.etl"
    env = measure.environment(options, OUT=report, FIRST=measure.WARM_UP, COUNT=options.frames, EXIT=1, PROFILE=1)
    xperf("-on", "PROC_THREAD+LOADER+PROFILE", "-SetProfInt", str(INTERVAL), "-BufferSize", "1024", "-MaxBuffers", "512")
    try:
        with open(folder / f"{scene}-{side}-{run}.log", "w") as log:
            process, _ = measure.launch(options, side, scene, options.frames, str(folder / "bench.json"), env, log)
            process.wait(timeout=300)
    finally:
        xperf("-d", str(trace))
    return json.loads(report.read_text()), trace


def samples(options, meter, trace):
    dump = trace.with_suffix(".csv")
    cache = str(trace.parent / "symcache")
    xperf("-i", str(trace), "-o", str(dump), "-symbols", "-a", "dumper",
          _NT_SYMBOL_PATH=options.symbols + r";srv*C:\symbols*https://msdl.microsoft.com/download/symbols", _NT_SYMCACHE_PATH=cache)
    markers, taken = {}, []
    with open(dump, encoding="utf-8", errors="replace") as file:
        for line in file:
            found = SAMPLE.match(line)
            if found:
                places = list(PLACE.finditer(line, found.end()))
                if places:
                    module = places[-1].group(1).strip()
                    function = line[places[-1].end():].rsplit(",", 2)[0].strip()
                else:
                    module, function = "unknown", ""
                taken.append((int(found[1]), found[2], int(found[3]), int(found[4]), module.lower(), function))
                continue
            found = MARKER.match(line)
            if found and int(found[2]) == meter["pid"]:
                markers[int(found[3])] = int(found[1])
    dump.unlink()
    trace.unlink()
    begin, end = (markers[meter["profile"][name]] for name in ["first", "last"])
    return [sample for sample in taken if begin <= sample[0] <= end]


def table(counts, frames, lines):
    total = sum(counts.values())
    rows = [f"| {name} | {count * INTERVAL / 10000 / frames:.3f} | {100 * count / total:.0f} % |" for name, count in counts.most_common(lines)]
    return ["", "| where | ms per frame | share |", "|---|---:|---:|", *rows, f"| all | {total * INTERVAL / 10000 / frames:.3f} | 100 % |", ""] if total else ["", "no samples", ""]


def main():
    options = arguments()
    folder = pathlib.Path(options.out)
    folder.mkdir(parents=True, exist_ok=True)
    text = [f"# CPU samples\n\nOne sample each {INTERVAL / 10:.1f} us on every processor, {options.runs} runs of {options.frames} frames added up. A name is the code that ran, not its callers."]
    for scene in options.scenes.split(","):
        for side in measure.SIDES:
            groups = collections.defaultdict(collections.Counter)
            frames = 0
            for run in range(options.runs):
                meter, trace = record(options, side, scene, folder, run)
                frames += options.frames
                for _, process, pid, thread, module, function in samples(options, meter, trace):
                    if pid == meter["pid"]:
                        where = "main thread" if thread == meter["profile"]["main"] else "other threads"
                        groups[where, "modules"][module] += 1
                        groups[where, "functions"][f"{module} {function[:110]}".replace("|", "/")] += 1
                    elif process.lower() == "dwm.exe":
                        groups["dwm.exe", "modules"][module] += 1
                        groups["dwm.exe", "functions"][f"{module} {function[:110]}".replace("|", "/")] += 1
            text.append(f"\n## {scene}, {side}")
            for where in ["main thread", "other threads", "dwm.exe"]:
                text.append(f"\n### {where}")
                text += table(groups[where, "modules"], frames, 8)
                text += table(groups[where, "functions"], frames, 15)
            (folder / "profile.md").write_text("\n".join(text) + "\n", encoding="utf-8")
            print(f"{scene} {side} sampled", flush=True)


main()
