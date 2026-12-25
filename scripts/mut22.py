"""mut22.py TREE : throwaway. CARRY_MUT=still|gapphotos (Rust) cull (Swift); prints the moved steps, keeps pictures that differ in CARRY_OUT"""
import sys; r=sys.argv[1]; g,st=r+"/Devkit/gpui/src/desktop/stage/",r+"/Devkit/desktop/"
def edit(p,a,b):
    s=open(p).read(); assert s.count(a)==1,(p,a,s.count(a)); open(p,"w").write(s.replace(a,b))
out='std::env::var("CARRY_MUT").is_ok_and(|out| out == "%s")'
edit(g+"carry/late.rs","            let is_still = |item: &Item| is_kept(item)","            let out = "+out%"still"+";\n            let is_still = |item: &Item| out || is_kept(item)")
edit(g+"carry/late.rs","                *item += painted;","                *item += if "+out%"gapphotos"+" { 0 } else { painted };")
edit(st+"Sources/LoomDesktop/RowReplay.swift","        if carry.isInPlace { carry.halt() }","        if carry.isInPlace, ProcessInfo.processInfo.environment[\"CARRY_MUT\"] != \"cull\" { carry.halt() }")
T=st+"Tests/LoomDesktopTests/SceneCarryTests.swift"
a="        XCTAssertGreaterThanOrEqual(painted.painted - carried.painted, least, name)\n"
edit(T,a,"        fputs(\"C moved \\(painted.painted - carried.painted) of \\(painted.painted), wanted \\(least): \\(name.prefix(60))\\n\", stderr)\n"+a)
edit(T,"                XCTFail(\"\\(name) differs after step \\(step)\")\n","                if let out = ProcessInfo.processInfo.environment[\"CARRY_OUT\"] {\n                    let base = out + \"/\" + String(name.map { $0.isLetter || $0.isNumber || $0 == \"-\" ? $0 : \"_\" }) + \"-\\(step)\"\n                    try? carried.picture.write(to: URL(fileURLWithPath: base + \"-moved.png\"))\n                    try? painted.picture.write(to: URL(fileURLWithPath: base + \"-painted.png\"))\n                }\n                XCTFail(\"\\(name) differs after step \\(step)\")\n")
