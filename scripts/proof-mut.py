"""proof-mut.py TREE : throwaway. CARRY_MUT takes one piece out, CARRY_TRACE=1 tells who paints and which condition asks for it.
Rust: gapphotos (0cc3afc7), zooms (33504e56), noawait (7f906ed7). Swift: rowplain (486396af), rowviews (7ffb3b47), dropin (a84a5cf6), awaits (14f8bdbd), nophoto (7f906ed7)"""
import sys; r=sys.argv[1]; g,st=r+"/Devkit/gpui/src/desktop/stage",r+"/Devkit/desktop/"
def edit(p,a,b):
    s=open(p).read(); assert s.count(a)==1,(p,a,s.count(a)); open(p,"w").write(s.replace(a,b))
out='std::env::var("CARRY_MUT").is_ok_and(|out| out == "%s")'
edit(g+"/carry/late.rs","                *item += painted;","                *item += if "+out%"gapphotos"+" { 0 } else { painted };")
edit(g+"/carry/late.rs","items.iter().all(is_kept))?","items.iter().all(|item| is_kept(item) && !("+out%"zooms"+" && matches!(item.shape, crate::desktop::stage::Shape::Text(_, _, _, _, _, true, ..)))))?")
edit(g+".rs","        if scale == 1. || !self.is_painting {","        if scale == 1. || !self.is_painting && !"+out%"zooms"+" {")
edit(g+"/carry.rs","        if !s.carry.awaited.contains(&photo) {","        if !s.carry.awaited.contains(&photo) && !"+out%"noawait"+" {")
S=st+"Sources/LoomDesktop/"
open(S+"SceneCarry.swift","a").write('\nlet carryMut = ProcessInfo.processInfo.environment["CARRY_MUT"] ?? ""\nlet carryTrace = ProcessInfo.processInfo.environment["CARRY_TRACE"] != nil\nfunc trace(_ text: @autoclosure () -> String) { if carryTrace { fputs("T \\(text())\\n", stderr) } }\n')
P=S+"Painter.swift"
edit(P,"carry.newRows.allSatisfy(contentEndsOutside) }","carry.newRows.allSatisfy(carryMut == \"rowplain\" ? endsOutside : carryMut == \"rowviews\" ? oldContentEndsOutside : contentEndsOutside) }\n\n    private func oldContentEndsOutside(_ e: Element) -> Bool { e.kind.isTransparent ? e.children.allSatisfy(oldContentEndsOutside) : endsOutside(e) }")
edit(P,"if pending, carry.isOpen || carry.isInPlace {","if pending, carry.isOpen || carry.isInPlace && carryMut != \"nophoto\" {")
edit(S+"RowReplay.swift","if carry.isInPlace { e.children","if carry.isInPlace, carryMut != \"dropin\" { e.children")
C=S+"SceneCarry.swift"
edit(C,"{ runtime.awaitsAnimation || painter","{ carryMut != \"awaits\" && runtime.awaitsAnimation || painter")
edit(C,"built.allSatisfy({ Self.holds($0.rows, $0.span) }) else { return false }","built.allSatisfy({ Self.holds($0.rows, $0.span) }) else { trace(\"refuse: content \\(content.height) -> \\(scroll.contentSize.height), offset kept \\(scroll.scrollOffset == offset), rows held \\(built.allSatisfy({ Self.holds($0.rows, $0.span) }))\"); return false }")
edit(C,"            guard rows.children.count == count + met else { return false }","            guard rows.children.count == count + met else { trace(\"refuse: rows let go\"); return false }")
edit(C,"        guard painter.newRowsStayOutside(in: scroll), painter","        guard painter.newRowsStayOutside(in: scroll) else { trace(\"refuse: \\(painter.carry.newRows.count) new rows, one does not stay outside, list flies \\(painter.carry.isFlying(above: scroll)): \\(painter.newRowsTold())\"); return false }\n        guard painter")
edit(C,"publishGeometry(feedback: .heldUntilSettled) else { return false }","publishGeometry(feedback: .heldUntilSettled) else { trace(\"refuse: photos, transitions, handlers or geometry\"); return false }")
edit(C,"        return !runtime.hasPendingChanges\n","        trace(\"pass \\(!runtime.hasPendingChanges), new rows \\(painter.carry.newRows.count)\")\n        return !runtime.hasPendingChanges\n")
edit(C,"        hasOpened = isOpen\n","        hasOpened = isOpen\n        trace(\"painted frame, plain \\(isPlain) starts \\(starts) flies \\(flies) opened \\(isOpen)\")\n")
edit(C,"        guard isOpen || isInPlace else { return }\n","        guard isOpen || isInPlace else { return }\n        if carryTrace { trace(\"halt \" + Thread.callStackSymbols.dropFirst().prefix(4).map { String($0.split(separator: \" \").dropFirst(1).joined(separator: \" \").prefix(150)) }.joined(separator: \" <- \")) }\n")
edit(P,"    func repaintKeptPhotos() -> Bool {","    func newRowsTold() -> String {\n        carry.newRows.map { row in\n            let looks = row.children.map { e in \"\\(e.kind) y \\(e.frame.minY) blur \\(look(e).blur) outside \\(endsOutside(e)) content \\(contentEndsOutside(e))\" }\n            return \"[row \\(row.locals.last?.asInt ?? -1) \\(row.kind) outside \\(contentEndsOutside(row)): \\(looks.joined(separator: \"; \"))]\"\n        }.joined(separator: \" \")\n    }\n\n    func repaintKeptPhotos() -> Bool {")
T=st+"Tests/LoomDesktopTests/SceneCarryTests.swift"
a="        XCTAssertGreaterThanOrEqual(painted.painted - carried.painted, least, name)\n"
edit(T,a,"        fputs(\"C moved \\(painted.painted - carried.painted) of \\(painted.painted), wanted \\(least): \\(name.prefix(60))\\n\", stderr)\n"+a)
edit(T,"            (carried, painted) = (try play(open, step","            trace(\"case \\(name.prefix(40)) steps \\(step)\")\n            (carried, painted) = (try play(open, step")
edit(T,"                time = Double(step + 1) / 120 + stage.ahead\n","                time = Double(step + 1) / 120 + stage.ahead\n                trace(\"step \\(step) carries \\(carries)\")\n")
W=r+"/Devkit/gpui/src/desktop/window.rs"
edit(W,"    let time = now();\n    if ASKED.get() ||","    let time = now();\n    if std::env::var_os(\"CARRY_TRACE\").is_some() {\n        let (redraw, alone) = PENDING.with_borrow(|p| (p.redraw, p.redraw_alone));\n        eprintln!(\"T host at {time:.4}: asked {} redraw {redraw} alone {alone} due {:?} {:?} visible {} reader {}\", ASKED.get(), PACED.get(), LINKED.get(), window.is_visible(), window.is_a11y_active() || access::is_active());\n    }\n    if ASKED.get() ||")
edit(W,"    let scene = carried.into_scene()?;\n","    let scene = carried.into_scene()?;\n    if std::env::var_os(\"CARRY_TRACE\").is_some() {\n        eprintln!(\"T host MOVED\");\n    }\n")
