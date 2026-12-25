"""mutate3.py TREE : takes one guard of the patches out at a time, tests of stage::hidden must fail each time; TREE has to be clean and is left clean"""
import subprocess, sys, os
tree=sys.argv[1]; d=tree+"/Devkit/gpui/src/desktop/"; h="stage/hidden.rs"; g="stage.rs"
cases=[
 ("box lets light through",h,"if color.a < 1. || *radii","if *radii"),
 ("box with a radius",h,"|| *radii != Corners::default() || *edges != Edges::default() {\n            return;","|| *edges != Edges::default() {\n            return;"),
 ("box with a border",h,"|| *edges != Edges::default() {\n            return;","{\n            return;"),
 ("clip of the box",h,"on_device([bounds, bounds, cover.clip], scale)","on_device([bounds, bounds, bounds], scale)"),
 ("clip of the photo below",h,"on_device([draw.bounds, draw.image, item.clip], scale)","on_device([draw.bounds, draw.image, draw.image], scale)"),
 ("patch on the box only",h,"photo[0].max(left), photo[1].max(top), photo[2].min(right), photo[3].min(bottom)]","photo[0], photo[1], photo[2], photo[3]]"),
 ("no patches at all",g,"below.paint_shared(item, scale, window);","let _ = (below, scale);"),
]
for name,f,a,b in cases:
    s=open(d+f).read(); assert s.count(a)==1,(name,s.count(a)); open(d+f,"w").write(s.replace(a,b))
    out=subprocess.run(["bash",os.path.expanduser("~/kit/rt2.sh"),os.path.basename(tree),"stage::hidden"],capture_output=True,text=True).stdout
    open(d+f,"w").write(s); failed=[l.split("::")[-1].split(" ")[0] for l in out.splitlines() if l.startswith("test ") and "FAILED" in l and "result" not in l]
    print(f"{name}: {'found by '+', '.join(failed) if failed else ('does not compile' if 'error' in out else 'NOT FOUND')}",flush=True)
