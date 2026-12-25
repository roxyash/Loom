"""cross.py : every run of main against every run of the branch, chat-fling-live, equal pictures of 240. still = the run whose window never gets the focus"""
import glob
L=lambda p:{int(l.split()[0]):l.split()[1] for l in open(p)}
S="/root/r/shots/"; runs={p.split("/")[-1][:-5]:L(p) for p in glob.glob(S+"focus/*.sums")}
runs["latermain-pair"]=L(S+"chat-fling-live/latermain.sums"); runs["later-pair"]=L(S+"chat-fling-live/later.sums")
eq=lambda a,b:sum(a.get(t)==b.get(t) for t in range(240)); still=runs["latermain-3600"]
A=sorted(r for r in runs if r.startswith("latermain")); B=sorted(r for r in runs if r.startswith("later-"))
print("| main \\ branch | equal to still | "+" | ".join(B)+" |")
for a in A: print("|",a,"|",eq(runs[a],still),"|"," | ".join(str(eq(runs[a],runs[b])) for b in B),"|")
print("| branch to still | |"," | ".join(str(eq(runs[b],still)) for b in B),"|")
