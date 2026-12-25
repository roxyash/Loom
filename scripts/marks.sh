# marks.sh TREE : tick mark, picture tool and app bench into a carry tree, throwaway
cd $1; d=Devkit/gpui/src/desktop
python3 -I - <<'P'
p="Devkit/gpui/src/desktop/window.rs"; s=open(p).read()
a="    let Some(tick) = TICK.get() else { return false };\n"; assert s.count(a)==1
s=s.replace(a,a+"    loom_flight_mark(0);\n")
b='#[cfg(feature = "capture")]\nfn idles() -> bool {'; assert s.count(b)==1
s=s.replace(b,'#[cfg(feature = "capture")]\n#[inline(never)]\nfn loom_flight_mark(frame: u32) {\n    std::hint::black_box(frame);\n}\n\n'+b)
open(p,"w").write(s)
P
python3 -I ~/kit/tools/shots.py $d/window.rs $d/mod.rs && cp ~/kit/tools/shots.rs $d/shots.rs; python3 -I ~/kit/apps/appbench.py Devkit/desktop/Sources/LoomDesktop/Bench.swift
