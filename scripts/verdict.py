"""verdict.py DATA FIRST AGAINST [VALUES] : scene x condition, ratio FIRST / AGAINST, met = median of the round ratios at or below 1.00; ~ = the rounds lie on both sides of 1.00"""
import json, statistics as st, sys
SC = ["media-grid-zoom", "media-grid-fling", "search-typing", "chat-fling-live", "sticker-grid-fling"]
C = [("time, all threads", "cpu", "process"), ("p95", "cpu", "process95"), ("p99", "cpu", "process99"), ("without driver", "cpu", "own"), ("main thread", "cpu", "main"), ("main p95", "cpu", "main95"), ("main p99", "cpu", "main99"), ("peak memory", "cpu", "hwm"), ("settled memory", "memory", "settledPss")]
data, a, b = sys.argv[1:4]; missed = []
print("| scene | " + " | ".join(c[0] for c in C) + " |\n|---" * 1 + "|" + "---|" * len(C))
for s in SC:
    row = []
    for title, kind, key in C:
        q = [t[a][key] / t[b][key] for t in map(json.loads, open(f"{data}/{kind}-{s}.jsonl")) if a in t and b in t]
        if not q: row.append("no run"); continue
        m = st.median(q); ok = m <= 1; near = "~" if min(q) <= 1 < max(q) else ""; row.append(f"{m:.2f}{near} {'met' if ok else 'NOT met'}")
        if not ok: missed.append((m, s, title, min(q), max(q)))
    print(f"| {s} | " + " | ".join(row) + " |")
print("\nNot met, largest first:\n"); [print(f"- {m:.2f} {s}, {t} ({x:.2f} to {y:.2f})") for m, s, t, x, y in sorted(missed, reverse=True)]
