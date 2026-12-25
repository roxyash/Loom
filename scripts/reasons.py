"""reasons.py LOG : for every painted step of 0...239 who asked for it, or why the kept scene was refused"""
import sys,re,subprocess,collections
ticks={}; now=None; pend=[]
for l in open(sys.argv[1],errors="replace"):
    if not l.startswith("WHY "): continue
    l=l[4:].rstrip()
    if l.startswith("tick "): now=int(l.split()[1]); ticks[now]=[]; continue
    if now is not None: ticks[now].append(l)
def short(l):
    l=subprocess.run(["/opt/swift/usr/bin/swift-demangle","--simplified"],input=l,capture_output=True,text=True).stdout.strip()
    l=re.sub(r"loom_gpui::desktop::|protocol witness for |partial apply for |thunk for [^<]*<|LoomRenderWindow\.redraw\(\) < |loom_host_redraw\(\) < |window::loom_host_redraw < ","",l); return " < ".join(l.split(" < ")[:6])[:330]
kinds=""
for t in range(240):
    e=ticks.get(t,[]); k="m" if "moved" in e else "p" if "painted" in e else "i"; kinds+=k
print(kinds,collections.Counter(kinds))
for t in range(240):
    if kinds[t]!="p": continue
    e=ticks[t]; p=e.index("painted"); print(f"step {t}")
    before=[x for x in ticks.get(t-1,[]) if x.startswith(("redraw","wake","again","HALT","lose","pace"))]
    # after the moved/painted mark of the step before: asks for this step
    for name,part in (("before",before),("in",e[:p])):
        for x,n in collections.Counter(short(x) if "<<" in x else x for x in part if not x.startswith(("again 0.016666","begin"))).items(): print(f"   {name}: {x}"+(f" x{n}" if n>1 else ""))
