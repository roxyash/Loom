import sys
p = sys.argv[1]; s = open(p).read()
old = '#[cfg(feature = "capture")]\nfn idles() -> bool {\n    let Some(tick) = TICK.get() else { return false };\n'
assert s.count(old) == 1 and "loom_flight_mark" not in s
s = s.replace(old, '#[cfg(feature = "capture")]\n#[inline(never)]\nfn loom_flight_mark(frame: u32) {\n    std::hint::black_box(frame);\n}\n\n' + old + '    loom_flight_mark(0);\n'); open(p, "w").write(s)
