"""mut20.py TREE : throwaway. CARRY_MUT=clip|seat|alone (Rust) photostep|cursor (Swift) takes one piece of check-wheel-20 out; prints the moved steps"""
import sys; r=sys.argv[1]; g,st=r+"/Devkit/gpui/src/desktop/stage/",r+"/Devkit/desktop/"
def edit(p,a,b):
    s=open(p).read(); assert s.count(a)==1,(p,a,s.count(a)); open(p,"w").write(s.replace(a,b))
out='std::env::var("CARRY_MUT").is_ok_and(|out| out == "%s")'
L=g+"carry/late.rs"
edit(L,"        let is_alone = self.late.iter()","        let clip = if "+out%"clip"+" { self.view } else { clip };\n        let seat = if "+out%"seat"+" { self.asides.len() } else { seat };\n        let is_alone = "+out%"alone"+" || self.late.iter()")
env='ProcessInfo.processInfo.environment["CARRY_MUT"] == "%s"'
edit(st+"Sources/LoomDesktop/Painter.swift","{ carry.repaintPhotos { !endsOutside($0) } }","{ "+env%"photostep"+" || carry.repaintPhotos { !endsOutside($0) } }")
edit(st+"Sources/LoomDesktop/Screen.swift","        if kind != shownCursor, painter.carry.flies {","        if kind != shownCursor, painter.carry.flies, !("+env%"cursor"+") {")
T=st+"Tests/LoomDesktopTests/SceneCarryTests.swift"
a="        XCTAssertGreaterThanOrEqual(painted.painted - carried.painted, least, name)\n"
edit(T,a,"        fputs(\"C moved \\(painted.painted - carried.painted) of \\(painted.painted), wanted \\(least): \\(name.prefix(60))\\n\", stderr)\n"+a)
