#!/usr/bin/env python3
"""order.py OBJECT FILE... : names of the functions of OBJECT that ran on the main thread, in the order of a walk through the call tree (callee after caller, the dearest callee first), without repeats. This is the shape of the calls, not their time"""
import collections, os, re, sys
sys.setrecursionlimit(100000); target, *files = sys.argv[1:]; done = {}; ran = set()
for path in files:
    names, obs = {}, {}; ob = cob = fn = to = None; skip = False; calls = collections.defaultdict(collections.Counter); called = set(); own = collections.Counter(); where = {}
    def look(t, s):
        m = re.match(r"\((\d+)\)(?: (.*))?", s)
        if m[2] is not None: t[m[1]] = m[2]
        return t[m[1]]
    for l in open(path, errors="replace"):
        l = l.rstrip("\n")
        if l.startswith("ob="): ob = os.path.basename(look(obs, l[3:]))
        elif l.startswith("cob="): cob = os.path.basename(look(obs, l[4:]))
        elif l.startswith("fn="): fn = (look(names, l[3:]).split("'")[0], ob); cob = None
        elif l.startswith("cfn="): to = (look(names, l[4:]).split("'")[0], cob or ob); cob = None
        elif l.startswith("calls="): skip = True
        elif l and l[0] in "0123456789+-*":
            v = int(l.split()[1]) if len(l.split()) > 1 else 0
            if skip:
                skip = False
                if to != fn: calls[fn][to] += v; called.add(to)
            else: own[fn] += v
    seen = set()
    def walk(roots):
        stack = [iter(roots)]
        while stack:
            f = next(stack[-1], None)
            if f is None: stack.pop(); continue
            if f in seen: continue
            seen.add(f)
            if f[1] == target: done.setdefault(f[0])
            stack.append(iter([c for c, _ in calls[f].most_common()]))
    every = set(own) | set(calls); walk(sorted((f for f in every if f not in called), key=lambda f: -sum(calls[f].values()))); walk(sorted(every, key=lambda f: -own[f]))
print("\n".join(n for n in done if not n.startswith("0x")))
