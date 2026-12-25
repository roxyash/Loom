"""mark.py WINDOW_RS : the mark of a bench tick into any main, throwaway"""
import sys
f = sys.argv[1]; s = open(f).read(); a = '#[cfg(feature = "capture")]\nfn idles() -> bool {\n    let Some(tick) = TICK.get() else { return false };\n'
assert s.count(a) == 1
open(f, "w").write(s.replace(a, '#[cfg(feature = "capture")]\n#[inline(never)]\nfn loom_flight_mark(frame: u32) {\n    std::hint::black_box(frame);\n}\n\n' + a + "    loom_flight_mark(0);\n"))
