"""mark.py WINDOW_RS : the mark of mark.patch, put in by its anchors where the patch does not apply any more"""
import sys
path = sys.argv[1]; s = open(path).read()
head = '#[cfg(feature = "capture")]\nfn idles() -> bool {\n    let Some(tick) = TICK.get() else { return false };\n'
assert s.count(head) == 1
s = s.replace(head, '#[cfg(feature = "capture")]\n#[inline(never)]\nfn loom_flight_mark(frame: u32) {\n    std::hint::black_box(frame);\n}\n\n' + head + "    loom_flight_mark(0);\n")
open(path, "w").write(s)
