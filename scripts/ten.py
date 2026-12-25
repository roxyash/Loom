"""ten.py FRAMES.json... : the ten change frames, the step after each, mean, p99, max of every count, M instructions"""
import json, sys, statistics as st
T = [2, 26, 50, 74, 98, 122, 146, 170, 194, 218]
print("| | mean of 240 | p99 | max | ten changes, mean | step after, mean | " + " | ".join(map(str, T)) + " |\n|" + "---|" * (len(T) + 6))
for p in sys.argv[1:]:
    r = {x["part"]: x["total"] / 1e6 for x in json.load(open(p))}; s = [r[f + 31] for f in range(240)]; o = sorted(s)
    print(f"| {p.split('/')[-2]} | {st.mean(s):.3f} | {o[237]:.2f} | {o[-1]:.2f} | {st.mean(s[t] for t in T):.2f} | {st.mean(s[t+1] for t in T):.2f} | " + " | ".join(f"{s[t]:.1f}" for t in T) + " |")
