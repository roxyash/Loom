"""cg.py : reads callgrind files written with --dump-line=no --separate-threads=yes"""
import re, collections
NAME = re.compile(r"\((\d+)\)(?: (.*))?$")

class Profile:
    def __init__(self, path):
        self.self_cost = collections.Counter()
        self.edges = collections.Counter()
        self.calls = collections.Counter()
        self.objects = {}
        self.total = 0
        names = {"fn": {}, "ob": {}}
        fn = ob = cob = callee = None
        expecting = False
        def name(kind, text):
            m = NAME.match(text)
            if not m: return text
            if m.group(2) is not None: names[kind][m.group(1)] = m.group(2)
            return names[kind].get(m.group(1), "?")
        for line in open(path, errors="replace"):
            line = line.rstrip("\n")
            if not line: continue
            c = line[0]
            if c.isdigit() or c in "+-*":
                parts = line.split()
                cost = int(parts[1]) if len(parts) > 1 else 0
                if expecting:
                    self.edges[fn, callee] += cost; expecting = False
                else:
                    self.self_cost[fn] += cost
                continue
            if line.startswith("fn="):
                fn = (name("fn", line[3:]), ob); self.objects[fn] = ob
            elif line.startswith("ob="): ob = name("ob", line[3:])
            elif line.startswith("cob="): cob = name("ob", line[4:])
            elif line.startswith("cfn="):
                callee = (name("fn", line[4:]), cob or ob); cob = None
            elif line.startswith("calls="):
                self.calls[fn, callee] += int(line[6:].split()[0]); expecting = True
            elif line.startswith("totals:") or line.startswith("summary:"):
                self.total = int(line.split()[1])
        self.callers = collections.defaultdict(list)
        self.callees = collections.defaultdict(list)
        for (a, b), cost in self.edges.items():
            self.callers[b].append((a, cost)); self.callees[a].append((b, cost))

    def inclusive(self, pattern):
        """cost of all entries from outside into functions that match, self recursion left out"""
        rule = re.compile(pattern)
        hit = {f for f in set(self.self_cost) | {b for _, b in self.edges} if rule.search(f[0])}
        return sum(cost for (a, b), cost in self.edges.items() if b in hit and a not in hit)

    def spread(self, owner):
        """self cost by group; functions without an owner give their cost to their callers in proportion to the edges"""
        functions = set(self.self_cost) | {f for e in self.edges for f in e}
        own = {f: owner(*f) for f in functions}
        share = {f: ({own[f]: 1.0} if own[f] else {}) for f in functions}
        neutral = [f for f in functions if not own[f]]
        for _ in range(40):
            for f in neutral:
                calls = [(a, c) for a, c in self.callers[f] if c > 0 and a != f]
                whole = sum(c for _, c in calls)
                if not whole:
                    share[f] = {"no caller": 1.0}; continue
                new = collections.Counter()
                for a, c in calls:
                    for g, part in share[a].items(): new[g] += part * c / whole
                share[f] = new
        result = collections.Counter()
        for f, cost in self.self_cost.items():
            rest = 1.0
            for g, part in share[f].items(): result[g] += cost * part; rest -= part
            if rest > 1e-6: result["loop"] += cost * rest
        return result
