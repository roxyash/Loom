"""memory.py PACKAGE SCENE JSON : runs the bench, reads /proc every 20 ms; the last values are those just before the end"""
import subprocess, sys, time
package, scene, path = sys.argv[1:]
run = subprocess.Popen(["./LoomDesktop", "--bench", scene, "--frames", "240", "--json", path], cwd=package, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
peak = private = most = 0; samples = 0
while run.poll() is None:
    try:
        status = open(f"/proc/{run.pid}/status").read(); roll = open(f"/proc/{run.pid}/smaps_rollup").read()
        now = int(status.split("VmHWM:")[1].split()[0]); mine = sum(int(l.split()[1]) for l in roll.splitlines() if l.startswith("Private_"))
        if mine: peak, private, most, samples = max(peak, now), mine, max(most, mine), samples + 1
    except (OSError, IndexError): pass
    time.sleep(0.02)
print(f"rc {run.returncode} VmHWM {peak} private at the end {private} most private {most} samples {samples}")
