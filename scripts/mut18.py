"""mut18.py TREE : throwaway. CARRY_MUT=gapfly|still|gapphotos (Rust) cull|repeat (Swift) takes one piece of 5e435b8d out; prints the moved steps"""
import sys; r=sys.argv[1]; g,st=r+"/Devkit/gpui/src/desktop/stage/",r+"/Devkit/desktop/"
def edit(p,a,b):
    s=open(p).read(); assert s.count(a)==1,(p,a,s.count(a)); open(p,"w").write(s.replace(a,b))
out='std::env::var("CARRY_MUT").is_ok_and(|out| out == "%s")'
edit(g+"carry.rs","                    return (now == then).then_some(());","                    return (now == then || "+out%"gapfly"+").then_some(());")
edit(g+"carry/late.rs","            let is_still = |item: &Item| is_kept(item)","            let out = "+out%"still"+";\n            let is_still = |item: &Item| out || is_kept(item)")
edit(g+"carry/late.rs","                *item += painted;","                *item += if "+out%"gapphotos"+" { 0 } else { painted };")
env='ProcessInfo.processInfo.environment["CARRY_MUT"] != "%s"'
edit(st+"Sources/LoomDesktop/RowReplay.swift","        if carry.isInPlace { carry.halt() }","        if carry.isInPlace, "+env%"cull"+" { carry.halt() }")
edit(st+"Sources/LoomDesktop/Painter.swift","fades.holds(e), !animations.isRepeating {","fades.holds(e), !animations.isRepeating || !("+env%"repeat"+") {")
T=st+"Tests/LoomDesktopTests/SceneCarryTests.swift"
a="        XCTAssertGreaterThanOrEqual(painted.painted - carried.painted, least, name)\n"
edit(T,a,"        fputs(\"C moved \\(painted.painted - carried.painted) of \\(painted.painted), wanted \\(least): \\(name.prefix(60))\\n\", stderr)\n"+a)
