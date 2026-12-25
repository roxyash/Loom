# memory.py PLAYS SCENE PKG... : peak memory as tools/arena takes it (peakMegabytes of the report, no --frames), one play of every package side by side, so all have the same load
import json, os, statistics as st, subprocess, sys, time
plays, scene, *pkgs = sys.argv[1:]; R = os.path.expanduser("~/r"); out = f"{R}/memory/{scene}"; os.makedirs(out, exist_ok=True); all_ = {p: [] for p in pkgs}
env = {**os.environ, "GPUI_RENDERER": "wgpu", "VK_ICD_FILENAMES": "/usr/share/vulkan/icd.d/" + sorted(f for f in os.listdir("/usr/share/vulkan/icd.d") if f.startswith("lvp_icd"))[0]}; env.pop("WAYLAND_DISPLAY", None)
for k in range(int(plays)):
    runs = {}
    for p in pkgs: runs[p] = subprocess.Popen(["xvfb-run", "-a", "-s", "-screen 0 1920x1440x24", "./LoomDesktop", "--bench", scene, "--json", f"{out}/{p}-{k}.json"], cwd=f"{R}/pkg/{p}", env=env, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL); time.sleep(1)
    for p in pkgs: runs[p].wait(timeout=900); r = json.load(open(f"{out}/{p}-{k}.json")); all_[p].append((r["peakMegabytes"], r["frames"], round(r["processMs"])))
base = None
for p, v in all_.items():
    m = [x[0] for x in v]; base = base or st.median(m); print(f"| {scene} | {p} | {st.median(m):.1f} | {min(m):.1f} to {max(m):.1f} | {(st.median(m) / base - 1) * 100:+.1f} % | {len(v)} plays, {v[0][1]} frames", flush=True)
json.dump(all_, open(f"{out}/all.json", "w"))
