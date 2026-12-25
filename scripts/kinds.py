"""kinds.py PID : resident memory of a program by kind of mapping at its largest sample, MB"""
import sys, time, re, os
def sample(pid):
    kinds, name, end = {}, None, None
    for l in open(f"/proc/{pid}/smaps"):
        m = re.match(r"([0-9a-f]+)-([0-9a-f]+) (\S+) \S+ \S+ \d+\s*(.*)", l)
        if m:
            a, b, path = int(m[1], 16), int(m[2], 16), m[4].strip()
            if path == "[heap]": name = "main arena"
            elif "memfd" in path or path.startswith(("/dev/shm", "/SYSV", "/dev/zero")): name = "shared"
            elif path.startswith("/"): name = "files"
            elif path: name = "stack"
            elif a % (64 << 20) == 0 and b - a < (64 << 20) and m[3] == "rw-p": name = "thread arenas"
            else: name = "anon mmap"
        elif l.startswith("Rss:"): kinds[name] = kinds.get(name, 0) + int(l.split()[1]); NAMES.add(path) if name == "shared" else None
    return kinds
NAMES = set()
best = (0, {})
while os.path.exists(f"/proc/{sys.argv[1]}"):
    try: k = sample(sys.argv[1])
    except OSError: break
    if sum(k.values()) > best[0]: best = (sum(k.values()), k)
    time.sleep(0.05)
print(sorted({re.sub(r"[0-9]+", "N", n) for n in NAMES})[:6]) if len(sys.argv) > 2 else None
print(f"total {best[0] / 1024:.1f} " + " ".join(f"{n}: {v / 1024:.1f}" for n, v in sorted(best[1].items())))
