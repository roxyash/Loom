"""muttap.py TREE : throwaway. CARRY_MUT=await takes e952b2bc out (Swift: a missing photo in a part in place is not noted; Rust: a noted one is not awaited); prints the moved steps"""
import sys; r=sys.argv[1]; d=r+"/Devkit/desktop/"
def edit(p,a,b):
    s=open(p).read(); assert s.count(a)==1,(p,a,s.count(a)); open(p,"w").write(s.replace(a,b))
edit(d+"Sources/LoomDesktop/Painter.swift","if pending, carry.isOpen || carry.isInPlace {","if pending, carry.isOpen || carry.isInPlace && ProcessInfo.processInfo.environment[\"CARRY_MUT\"] != \"await\" {")
edit(r+"/Devkit/gpui/src/desktop/stage/carry.rs","(awaited.contains(&photo) || ","(awaited.contains(&photo) && !std::env::var(\"CARRY_MUT\").is_ok_and(|out| out == \"await\") || ")
a="        XCTAssertGreaterThanOrEqual(painted.painted - carried.painted, least, name)\n"
edit(d+"Tests/LoomDesktopTests/SceneCarryTests.swift",a,"        fputs(\"C moved \\(painted.painted - carried.painted) of \\(painted.painted), wanted \\(least): \\(name.prefix(60))\\n\", stderr)\n"+a)
