"""mutate2.py TREE : takes one guard of the cut background out at a time, tests of stage::hidden must fail each time; TREE has to be clean and is left clean"""
import subprocess, sys, os
tree=sys.argv[1]; d=tree+"/Devkit/gpui/src/desktop/"; h="stage/hidden.rs"; g="stage.rs"
cases=[
 ("background lets light through",h,"if color.a < 1. || *radii","if *radii"),
 ("background with a radius",h,"|| *radii != Corners::default() || *edges != Edges::default() || columns","|| *edges != Edges::default() || columns"),
 ("background with a border",h,"|| *edges != Edges::default() || columns","|| columns"),
 ("photo fades",h,"Shape::Image(draw) if draw.opacity >= 1. && draw.radii == Corners::default() && media","Shape::Image(draw) if draw.radii == Corners::default() && media"),
 ("photo with a radius",h,"Shape::Image(draw) if draw.opacity >= 1. && draw.radii == Corners::default() && media","Shape::Image(draw) if draw.opacity >= 1. && media"),
 ("photo lets light through",h,"draw.radii == Corners::default() && media::is_opaque(&draw.data) => {","draw.radii == Corners::default() => {"),
 ("clip of the photo",h,"hidden += open.close(on_device(draw.bounds.intersect(&draw.image).intersect(&item.clip), scale));","hidden += open.close(on_device(draw.bounds.intersect(&draw.image), scale));"),
 ("place of the picture in it",h,"hidden += open.close(on_device(draw.bounds.intersect(&draw.image).intersect(&item.clip), scale));","hidden += open.close(on_device(draw.bounds.intersect(&item.clip), scale));"),
 ("first cell rounded down",h,"/ CELL).ceil().max(0.) as usize;\n            let last","/ CELL).floor().max(0.) as usize;\n            let last"),
 ("last cell rounded up",h,"((to - start) / CELL).floor()","((to - start) / CELL).ceil()"),
 ("groups and layers",h,"Shape::Group(..) | Shape::Backdrop(_) | Shape::Glass(_) | Shape::Blend(..) => return None,\n                _ => {}","_ => {}"),
 ("paint again after a lost photo",g,"open.filter(|_| media::lost() > lost)","open.filter(|_| false)"),
]
for name,f,a,b in cases:
    s=open(d+f).read(); assert s.count(a)==1,(name,s.count(a)); open(d+f,"w").write(s.replace(a,b))
    out=subprocess.run(["bash",os.path.expanduser("~/kit/rt2.sh"),os.path.basename(tree),"stage::hidden"],capture_output=True,text=True).stdout
    open(d+f,"w").write(s); failed=[l.split("::")[-1].split(" ")[0] for l in out.splitlines() if l.startswith("test ") and "FAILED" in l and "result" not in l]
    print(f"{name}: {'found by '+', '.join(failed) if failed else ('does not compile' if 'error' in out else 'NOT FOUND')}",flush=True)
