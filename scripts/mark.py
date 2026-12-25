"""mark.py WINDOW_RS : the tick mark for callgrind, placed by the function idles, so that changes near it don't matter; throwaway"""
import sys
p = sys.argv[1]; s = open(p).read()
head = '#[cfg(feature = "capture")]\nfn idles() -> bool {\n    let Some(tick) = TICK.get() else { return false };\n'
assert s.count(head) == 1
s = s.replace(head, '#[cfg(feature = "capture")]\n#[inline(never)]\nfn loom_flight_mark(frame: u32) {\n    std::hint::black_box(frame);\n}\n\n' + head + "    loom_flight_mark(0);\n")
open(p, "w").write(s)
