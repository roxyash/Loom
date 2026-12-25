# mutate.py : takes one guard out at a time and runs the tests of the branch
import subprocess, os
root = os.path.expanduser("~/r/tree-test/Devkit/gpui/src/desktop/")
H, M = "stage/hidden.rs", "media.rs"
L = [
 ("clip", H, "self.clip == next.clip && !next", "!next"),
 ("outside", H, "&& !next.is_outside() ", ""),
 ("opacity", H, "&& draw.opacity >= 1. && draw.radii == Corners::default()\n            && spans", "&& draw.radii == Corners::default()\n            && spans"),
 ("radii", H, "&& draw.radii == Corners::default()\n            && spans", "\n            && spans"),
 ("bounds", H, "&& spans(draw.bounds) && spans(draw.image)", "&& spans(draw.image)"),
 ("image", H, "&& spans(draw.bounds) && spans(draw.image)", "&& spans(draw.bounds)"),
 ("opaque", H, " && media::stays_opaque(&draw.data)", ""),
 ("thin", H, "pixels(keep_thin(*bounds, scale))", "pixels(*bounds)"),
 ("snap", H, ".map(|edge| snapped(edge, scale))", ".map(|edge| f32::from(edge) * scale)"),
 ("first", M, "learn(known, image, None));\n            false", "learn(known, image, None));\n            is_opaque(image)"),
 ("second", M, "Some(None) => is_opaque(image),", "Some(None) => true,"),
 ("blocks", M, ".chunks(OPAQUE_BLOCK).all(are_opaque)", ".chunks(OPAQUE_BLOCK).take(1).all(are_opaque)"),
 ("failed", M, "            OPAQUE.with_borrow_mut(|known| learn(known, &self.data, Some(false)));\n", ""),
]
import sys
for name, f, a, b in L:
    if sys.argv[1:] and name not in sys.argv[1:]: continue
    p = root + f; s = open(p).read(); assert s.count(a) == 1, (name, s.count(a)); open(p, "w").write(s.replace(a, b))
    try: out = subprocess.run(["bash", os.path.expanduser("~/kit/rt.sh"), "stage::hidden::", "one_pixel_that"], capture_output=True, text=True).stdout
    finally: open(p, "w").write(s)
    failed = [l.split("::")[-1] for l in out.splitlines() if l.endswith("FAILED")]
    print(name, "|", ", ".join(failed) or ("none" if "test result: ok" in out else "NOT BUILT " + out[:400]), flush=True)
print("done", flush=True)
