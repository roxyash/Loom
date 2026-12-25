"""trace.py TREE : throwaway, says on stderr who ended the kept scene and why a frame was not moved"""
import sys, re; r=sys.argv[1]
def edit(f, pairs):
    p=f"{r}/{f}"; s=open(p).read()
    for a,b in pairs: assert s.count(a)==1,(f,a,s.count(a)); s=s.replace(a,b)
    open(p,"w").write(s)
S="Devkit/desktop/Sources/LoomDesktop/"
edit(S+"SceneCarry.swift",[
 ("    func halt() {\n        guard isOpen || isInPlace else { return }\n","    func halt(_ f: StaticString = #fileID, _ l: UInt = #line) {\n        guard isOpen || isInPlace else { return }\n        fputs(\"T halt \\(f):\\(l)\\n\", stderr)\n"),
 ("    func interrupt() {\n","    func interrupt() {\n        fputs(\"T interrupt\\n\", stderr)\n"),
 ("        hasOpened = isOpen\n","        hasOpened = isOpen\n        fputs(\"T begin open \\(isOpen) plain \\(isPlain) starts \\(starts) flies \\(flies) reopens \\(reopens)\\n\", stderr)\n"),
])
edit(S+"Painter.swift",[
 ("        carry.join(self)\n",'''        if !carries {
            let why: [(String, Bool)] = [("mayCarry", mayCarry), ("tilts", tilts.isEmpty), ("cubes", cubes.isEmpty), ("swipes", swipes.isEmpty), ("presses", presses.isEmpty), ("pressed", pressed == nil), ("fades", fades.isEmpty), ("poses", poses.isEmpty), ("rowMoves", rowMoves.isEmpty), ("pulses", pulses.isEmpty), ("swells", swells.isEmpty), ("transitions", transitions.isEmpty), ("raised", !holdsRaised), ("holdsContent", !holdsContent), ("between", !isBetweenFrames), ("presented", presented.isEmpty), ("exact", exactFrames.isEmpty), ("blend", !usesBlend), ("onlyFlies", animations.onlyFlies), ("isCalm", isCalm)]
            fputs("T not plain: \\(why.filter { !$0.1 }.map(\\.0).joined(separator: " ")) own \\(carry === ownCarry)\\n", stderr)
        }
        carry.join(self)
'''),
])
D="Devkit/gpui/src/desktop/"
edit(D+"stage/carry.rs",[
 ("    pub(super) fn lose(&mut self) {\n","    #[track_caller]\n    pub(super) fn lose(&mut self) {\n        if self.is_open || self.kept.is_some() { eprintln!(\"T lose {}\", std::panic::Location::caller()); }\n"),
])
p=f"{r}/{D}window.rs"; s=open(p).read()
i=s.index("fn carried_frame("); j=s.index("    let carried = stage::carry::carried(time)?;",i)
body=s[i:j]; k=body.index("        return None;")
body=body[:k]+'        eprintln!("T asked {} redraw {} paced {:?} at {time}", ASKED.get(), PENDING.with_borrow(|p| p.redraw), PACED.get());\n'+body[k:]
s=s[:i]+body+'    let Some(carried) = stage::carry::carried(time) else { eprintln!("T not carried at {time}"); return None };\n'+s[j+len("    let carried = stage::carry::carried(time)?;\n"):]
s=s.replace("    media::read_asked();\n    loom_host_fly();\n","    media::read_asked();\n    eprintln!(\"T moved at {time}\");\n    loom_host_fly();\n",1)
s,n=re.subn(r'pub fn loom_host_redraw\(\) \{\n', 'pub fn loom_host_redraw() {\n    eprintln!("T redraw");\n', s); assert n==1,n
open(p,"w").write(s)
