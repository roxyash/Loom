"""lost.py MAIN RESULT BASE BRANCH : lines of MAIN that RESULT lacks and that BRANCH did not take out of BASE, file by file"""
import subprocess, sys, collections
main, result, base, branch = sys.argv[1:]
def gone(a, b):
    out, f = collections.defaultdict(collections.Counter), None
    for l in subprocess.run(["git", "diff", "--no-renames", "-U0", a, b], capture_output=True, text=True).stdout.splitlines():
        if l.startswith("--- "): f = l[6:]
        elif l.startswith("-"): out[f][l[1:].strip()] += 1
    return out
a, b = gone(main, result), gone(base, branch)
print("files that differ from main:", len(subprocess.run(["git", "diff", "--name-only", main, result], capture_output=True, text=True).stdout.split()), "lines of main gone:", sum(sum(c.values()) for c in a.values()))
for f in a:
    for l, n in (a[f] - b[f]).items():
        if l: print(f"{f}: {l}")
