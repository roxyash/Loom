# memory.py PLAYS SCENE PKG... : peak memory as tools/arena takes it (peakMegabytes of the report, no --frames), plays in turns, one at a time
import json, os, statistics as st, subprocess, sys, time
plays, scene, *pkgs = sys.argv[1:]; R = os.path.expanduser("~/r"); out = f"{R}/memory/{scene}"; os.makedirs(out, exist_ok=True); all_ = {p: [] for p in pkgs}
env = {**os.environ, "GPUI_RENDERER": "wgpu", "VK_ICD_FILENAMES": "/usr/share/vulkan/icd.d/" + sorted(f for f in os.listdir("/usr/share/vulkan/icd.d") if f.startswith("lvp_icd"))[0]}; env.pop("WAYLAND_DISPLAY", None)
for k in range(int(plays)):
    for p in pkgs if k % 2 == 0 else pkgs[::-1]:
        path = f"{out}/{p}-{k}.json"; began = time.time()
        done = subprocess.run(["xvfb-run", "-a", "-s", "-screen 0 1920x1440x24", "./LoomDesktop", "--bench", scene, "--json", path], cwd=f"{R}/pkg/{p}", env=env, capture_output=True, text=True, timeout=900)
        r = json.load(open(path)); all_[p].append((r["peakMegabytes"], r["frames"], round(time.time() - began, 1)))
base = None
for p, v in all_.items():
    m = [x[0] for x in v]; base = base or st.median(m); print(f"| {scene} | {p} | {st.median(m):.1f} | {min(m):.1f} to {max(m):.1f} | {(st.median(m) / base - 1) * 100:+.1f} % | {v[0][1]} frames, {v[0][2]} s", flush=True)
json.dump(all_, open(f"{out}/all.json", "w"))
