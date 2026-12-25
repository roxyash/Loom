"""mut13.py RUSTTREE SWIFTTREE : after trace.py, throwaway. CARRY_MUT=forget|leftstep|outside|row|snaps|arrival takes one fix out at run time, prints the number of moved steps"""
import sys; g,st=sys.argv[1]+"/Devkit/gpui/src/desktop/",sys.argv[2]+"/Devkit/desktop/"
def edit(p,a,b):
    s=open(p).read(); assert s.count(a)==1,(p,a,s.count(a)); open(p,"w").write(s.replace(a,b))
edit(g+"window.rs","    let is_arrival = ARRIVED.take() == Some(true);\n","    let is_arrival = ARRIVED.take() == Some(true) || std::env::var(\"CARRY_MUT\").is_ok_and(|out| out == \"arrival\") && PENDING.with_borrow(|p| p.arrival);\n")
C,P=st+"Sources/LoomDesktop/SceneCarry.swift",st+"Sources/LoomDesktop/Painter.swift"
edit(C,"final class SceneCarry {\n","let carryMut = ProcessInfo.processInfo.environment[\"CARRY_MUT\"] ?? \"\"\n\nfinal class SceneCarry {\n")
edit(C,"            owners[piece.owner].painter?.animations.dropMotions(in: piece.element)\n","            if carryMut == \"forget\" { owners[piece.owner].painter?.animations.forget(piece.element) } else { owners[piece.owner].painter?.animations.dropMotions(in: piece.element) }\n")
edit(C,"        painter.carry.dropLeft()\n        guard let scroll","        if carryMut != \"leftstep\" { painter.carry.dropLeft() }\n        guard let scroll")
edit(C,"slides: slides, snaps: !canvas.clips.isEmpty)","slides: slides, snaps: carryMut != \"snaps\" && !canvas.clips.isEmpty)")
edit(P,"        if !isVisible { carry.rest() }\n","        if !isVisible, carryMut != \"outside\" { carry.rest() }\n")
edit(P,"if carry.isOpen, row.pictures.contains(where: \\.isAwaited)","if carry.isOpen, carryMut == \"row\" ? !row.pictures.isEmpty : row.pictures.contains(where: \\.isAwaited)")
T=st+"Tests/LoomDesktopTests/SceneCarryTests.swift"
edit(T,"        XCTAssertGreaterThanOrEqual(painted.painted - carried.painted, least, name)\n","        fputs(\"C moved \\(painted.painted - carried.painted) of \\(painted.painted), wanted \\(least): \\(name.prefix(60))\\n\", stderr)\n        XCTAssertGreaterThanOrEqual(painted.painted - carried.painted, least, name)\n")
edit(T,"        for step in steps {\n            (carried, painted)","        for step in ProcessInfo.processInfo.environment[\"CARRY_LAST\"] == \"1\" ? steps.upperBound...steps.upperBound : steps {\n            fputs(\"T case \\(name) steps \\(step)\\n\", stderr)\n            (carried, painted)")
