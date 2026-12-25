# mutate.py [NAME...] : takes one guard out at a time and runs the tests of the branch
import subprocess, os, sys
root = os.path.expanduser("~/r/tree-test/Devkit/gpui/src/desktop/")
H, M = "stage/hidden.rs", "media.rs"
L = [
 ("clip", H, "self.clip == next.clip && !next", "!next"),
 ("bounds", H, "&& spans(draw.bounds) && spans(draw.image)", "&& spans(draw.image)"),
 ("image", H, "&& spans(draw.bounds) && spans(draw.image)", "&& spans(draw.bounds)"),
 ("opaque", H, " && media::is_opaque(&draw.data)\n    }", "\n    }"),
 ("thin", H, "pixels(keep_thin(*bounds, scale))", "pixels(*bounds)"),
 ("known", M, "        if let Some(&opaque) = known.get(&image.id.0) {\n            return opaque;\n        }\n", ""),
 ("blocks", M, ".chunks(OPAQUE_BLOCK).all(are_opaque)", ".chunks(OPAQUE_BLOCK).take(1).all(are_opaque)"),
 ("failed", M, "            OPAQUE.with_borrow_mut(|known| learn(known, &self.data, false));\n", ""),
]
for name, f, a, b in L:
    if sys.argv[1:] and name not in sys.argv[1:]: continue
    p = root + f; s = open(p).read(); assert s.count(a) == 1, (name, s.count(a)); open(p, "w").write(s.replace(a, b))
    try: out = subprocess.run(["bash", os.path.expanduser("~/kit/rt.sh"), "stage::hidden::", "one_pixel_that"], capture_output=True, text=True).stdout
    finally: open(p, "w").write(s)
    failed = [l.split("::")[-1] for l in out.splitlines() if l.endswith("FAILED")]
    print(name, "|", ", ".join(failed) or ("none" if "test result: ok" in out else "NOT BUILT " + out[:400]), flush=True)
print("done", flush=True)
