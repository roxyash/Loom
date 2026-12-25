"""mut9.py RUSTTREE SWIFTTREE : throwaway, CARRY_MUT=layer|photos|row|rows takes one fix of check-wheel-9 out at run time, prints the number of moved steps"""
import sys; rt,st=sys.argv[1]+"/Devkit/gpui/src/desktop/stage/",sys.argv[2]+"/Devkit/desktop/"
def edit(p,a,b):
    s=open(p).read(); assert s.count(a)==1,(p,a,s.count(a)); open(p,"w").write(s.replace(a,b))
edit(rt+"carry.rs","const EARLY: f64 = 1e-6;\n","const EARLY: f64 = 1e-6;\n\npub(super) fn is_out(name: &str) -> bool {\n    std::env::var(\"CARRY_MUT\").is_ok_and(|out| out == name)\n}\n")
edit(rt+"carry.rs","            if s.is_layered() {\n                s.carry.lose();","            if s.is_layered() && !is_out(\"layer\") {\n                s.carry.lose();")
edit(rt+"carry.rs",".filter(|_| !s.is_layered());",".filter(|_| !s.is_layered() || is_out(\"layer\"));")
edit(rt+"replay.rs","        self.frame.photos.extend(photos.map(","        if !super::carry::is_out(\"photos\") { self.frame.photos.extend(photos.map(")
edit(rt+"replay.rs","(item - start + from, *photo)));","(item - start + from, *photo))); }")
P=st+"Sources/LoomDesktop/Painter.swift"
edit(P,"final class Painter {\n","let carryMut = ProcessInfo.processInfo.environment[\"CARRY_MUT\"] ?? \"\"\n\nfinal class Painter {\n")
edit(P,"if carry.isOpen, row.pictures.contains(where: \\.isAwaited)","if carry.isOpen, carryMut == \"row\" ? !row.pictures.isEmpty : row.pictures.contains(where: \\.isAwaited)")
edit(P,"carry.newRows.isEmpty || !carry.isFlying(above: e) && carry","carry.newRows.isEmpty || (carryMut == \"rows\" || !carry.isFlying(above: e)) && carry")
edit(st+"Tests/LoomDesktopTests/SceneCarryTests.swift","        XCTAssertGreaterThanOrEqual(painted.painted - carried.painted, least, name)\n","        fputs(\"T moved \\(painted.painted - carried.painted) of \\(painted.painted), wanted \\(least): \\(name.prefix(60))\\n\", stderr)\n        XCTAssertGreaterThanOrEqual(painted.painted - carried.painted, least, name)\n")
