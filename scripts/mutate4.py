"""mutate3.py TREE : takes one guard of the patches out at a time, tests of stage::hidden must fail each time; TREE has to be clean and is left clean"""
import subprocess, sys, os
tree=sys.argv[1]; d=tree+"/Devkit/gpui/src/desktop/"; h="stage/hidden.rs"; g="stage.rs"
cases=[
 ("clip of the box",h,"on_device([bounds, bounds, cover.clip], scale)","on_device([bounds, bounds, bounds], scale)"),
]
for name,f,a,b in cases:
    s=open(d+f).read(); assert s.count(a)==1,(name,s.count(a)); open(d+f,"w").write(s.replace(a,b))
    out=subprocess.run(["bash",os.path.expanduser("~/kit/rt2.sh"),os.path.basename(tree),"stage::hidden"],capture_output=True,text=True).stdout
    open(d+f,"w").write(s); failed=[l.split("::")[-1].split(" ")[0] for l in out.splitlines() if l.startswith("test ") and "FAILED" in l and "result" not in l]
    print(f"{name}: {'found by '+', '.join(failed) if failed else ('does not compile' if 'error' in out else 'NOT FOUND')}",flush=True)
