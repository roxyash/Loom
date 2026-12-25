"""shots.py OUT SCENE STEP... : stops each program at a step and saves its window (SIDE=COMMAND in $SIDES, one per line)"""
import os, pathlib, signal, subprocess, sys, time, shlex, re
out = pathlib.Path(sys.argv[1]); out.mkdir(parents=True, exist_ok=True); scene = sys.argv[2]
base = pathlib.Path(os.environ["NB"]); size = re.search(r'"width":\s*(\d+),\s*"height":\s*(\d+)', open(base / f"out/data/{scene}.jsonl").read(400)).groups()
for line in os.environ["SIDES"].splitlines():
    side, call = line.split("=", 1); call = shlex.split(call)
    call += ["--bench", scene, "--frames", "240", "--json", os.devnull] if side.startswith(("loom", "carry")) else ["--scene", scene, "--data", str(base / "out/data"), "--frames", "240", "--settle", "620", "--pace", "9"]
    for step in map(int, sys.argv[3:]):
        env = dict(os.environ, QT_QPA_PLATFORM="xcb", VK_INSTANCE_LAYERS="VK_LAYER_LOOM_frame_meter", VK_LAYER_PATH=str(base / "out/meter"), LD_PRELOAD=str(base / "out/meter/libframe_meter.so"), FRAME_METER_STOP=str(30 + step + 1), FRAME_METER_FINISH="1")
        p = subprocess.Popen(call, env=env, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
        while open(f"/proc/{p.pid}/stat").read().rsplit(")", 1)[1].split()[0] not in "TZ": time.sleep(0.05)
        time.sleep(0.4); w, h = map(int, size)
        g = subprocess.run("xdotool search --onlyvisible --name " + scene + " | tail -1 | xargs xdotool getwindowgeometry", shell=True, capture_output=True, text=True).stdout
        x, y = map(int, re.search(r"Position: (-?\d+),(-?\d+)", g).groups())
        subprocess.run(["import", "-window", "root", "-crop", f"{w}x{h}+{x}+{y}", "+repage", str(out / f"{scene}-{step}-{side}.png")], check=True)
        p.send_signal(signal.SIGKILL); p.wait()
