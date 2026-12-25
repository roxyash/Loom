"""times.py SCENE ROUNDS CORES PKG... : plays in turns, the order turns around each round. process = processor time of all threads per step (processMs / frames of the report, as tools/arena), frame = mean of frameMs"""
import json, os, random, statistics as st, subprocess, sys, time
scene, rounds, cores, *pkgs = sys.argv[1:]
R = os.environ.get("R", os.path.expanduser("~/r")); r, w = os.pipe()
x = subprocess.Popen(["Xvfb", "-displayfd", str(w), "-screen", "0", "1920x1440x24"], pass_fds=[w], stderr=subprocess.DEVNULL); os.close(w)
env = dict(os.environ, DISPLAY=":" + os.read(r, 20).decode().strip(), GPUI_RENDERER="wgpu", SWIFT_DETERMINISTIC_HASHING="1", VK_ICD_FILENAMES="/usr/share/vulkan/icd.d/lvp_icd.json"); env.pop("WAYLAND_DISPLAY", None)
hold = subprocess.Popen([f"{R}/tool/hold", scene, "3600"], env=env, stderr=subprocess.DEVNULL)
rows = {p: [] for p in pkgs}; whole = []
for n in range(int(rounds)):
    for k, p in enumerate(pkgs if n % 2 == 0 else pkgs[::-1]):
        out = f"/tmp/times-{os.getpid()}.json"
        subprocess.run(["taskset", "-c", cores, "./LoomDesktop", "--bench", scene, "--frames", "240", "--json", out], cwd=f"{R}/pkg/{p.rstrip('+')}", env=env, check=True, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
        j = json.load(open(out)); os.remove(out)
        rows[p].append({"process": j["processMs"] / j["frames"], "frame": st.mean(j["frameMs"]), "load": os.getloadavg()[0]})
        whole.append({"round": n, "run": p, **rows[p][-1]})
hold.kill(); x.kill()
json.dump(whole, open(f"times-{scene}.json", "w"))
print("| value | " + " | ".join(rows) + " | " + " | ".join(f"{p} / {pkgs[0]}, median of the rounds (quartiles)" for p in pkgs[1:]) + " |")
for v in ("process", "frame"):
    line = [f"{st.median(q[v] for q in rows[p]):.3f}" for p in pkgs]
    for p in pkgs[1:]:
        q = [a[v] / b[v] for a, b in zip(rows[p], rows[pkgs[0]])]; c = st.quantiles(q, n=4)
        line.append(f"{st.median(q):.3f} ({c[0]:.3f} to {c[2]:.3f})")
    print(f"| {v} | " + " | ".join(line) + " |")
