"""why.py TREE : throwaway log, for every tick who asked for a frame and why the kept scene was refused"""
import sys, re, pathlib
t = pathlib.Path(sys.argv[1]); g = t/"Devkit/gpui/src/desktop"; d = t/"Devkit/desktop/Sources/LoomDesktop"
def edit(path, *pairs):
    s = path.read_text()
    for old, new in pairs:
        assert s.count(old) == 1, (path.name, s.count(old), old); s = s.replace(old, new)
    path.write_text(s)
edit(g/"window.rs",
 ("fn idles() -> bool {\n", '''fn idles() -> bool {
    WHY_TICK.set(WHY_TICK.get() + 1);
    eprintln!("WHY tick {}", WHY_TICK.get());
'''),
 ('#[cfg(feature = "capture")]\nfn idles()', '''thread_local! { static WHY_TICK: Cell<i32> = const { Cell::new(-31) }; }

pub fn why(what: &str) {
    if WHY_TICK.get() < -1 { return }
    let trace = std::backtrace::Backtrace::force_capture().to_string();
    let names: Vec<&str> = trace.lines().filter(|l| !l.trim_start().starts_with("at ")).filter_map(|l| l.split_once(": ").map(|p| p.1.trim())).filter(|n| !n.contains("backtrace") && !n.contains("window::why") && !n.contains("loom_why")).take(9).collect();
    eprintln!("WHY {what} << {}", names.join(" < "));
}

#[unsafe(no_mangle)]
pub extern "C" fn loom_why(kind: u32, value: f64) {
    match kind { 1 => why(&format!("again {value:.4}")), 2 => why("spoil"), 3 => why("halt"), 4 => why("wait-unknown"), 6 => why("rowhalt"), _ => why("other") }
}

#[cfg(feature = "capture")]
fn idles()'''),
 ("    let is_arrival = ARRIVED.take() == Some(true);\n", '    let is_arrival = ARRIVED.take() == Some(true);\n    why(if is_arrival { "redraw-arrival" } else { "redraw" });\n'),
 ("pub fn loom_host_wake(seconds: f64) {\n", 'pub fn loom_host_wake(seconds: f64) {\n    if seconds <= 0.02 { why(&format!("wake {seconds:.4}")); }\n'),
 ("|| access::is_active() {\n        return None;", '''|| access::is_active() {
        eprintln!("WHY refused: asked {} redraw {} paced {} invisible {} access {}", ASKED.get(), PENDING.with_borrow(|p| p.redraw), PACED.get().is_some_and(|due| time >= due), !window.is_visible(), access::is_active());
        return None;'''),
 ("    let carried = stage::carry::carried(time)?;\n", '    let carried = stage::carry::carried(time);\n    if carried.is_none() { eprintln!("WHY carried none"); }\n    let carried = carried?;\n'),
 ("    let scene = carried.shown()?;\n", '    let scene = carried.shown();\n    if scene.is_none() { eprintln!("WHY shown none"); }\n    let scene = scene?;\n    eprintln!("WHY moved");\n'),
 ("        STAGED_AT.set(time);\n", '        STAGED_AT.set(time);\n        eprintln!("WHY painted");\n'),
)
s = (g/"stage/carry.rs").read_text(); head, tail = s.split("#[cfg(test)]\nmod tests {", 1)
def one(old, new):
    global head
    assert head.count(old) == 1, (head.count(old), old); head = head.replace(old, new)
one("    pub(super) fn lose(&mut self) {\n", '    pub(super) fn lose(&mut self) {\n        if self.is_open || self.kept.is_some() { window::why("lose"); }\n')
one("        if !(is_whole && self.place() && !self.ends.is_empty()) {\n", '        let placed = is_whole && self.place();\n        if !(placed && !self.ends.is_empty()) {\n            eprintln!("WHY settle: movable {is_whole} placed {placed} curves {}", self.ends.len());\n')
one("spot.sides != part.spot.sides {\n                return None;", 'spot.sides != part.spot.sides {\n                eprintln!("WHY follow: returns {returns} snaps {}", part.place.snaps);\n                return None;')
one("    let (start, ends) = stage(|s| {\n        let carry = &mut s.carry;\n        carry.kept.as_ref()?;\n", '''    stage(|s| if s.carry.kept.is_some() && !s.carry.ends.iter().any(|end| time < end - EARLY) { eprintln!("WHY landed"); });
    let (start, ends) = stage(|s| {
        let carry = &mut s.carry;
        carry.kept.as_ref()?;
''')
one("pub fn carried(time: f64) -> Option<Carried> {\n", '''pub fn carried(time: f64) -> Option<Carried> {
    stage(|s| if s.carry.kept.is_none() || time >= s.carry.until - EARLY { eprintln!("WHY kept {} calls {} until {}", s.carry.kept.is_some(), s.carry.calls.is_some(), time >= s.carry.until - EARLY); });
''')
(g/"stage/carry.rs").write_text(head + "#[cfg(test)]\nmod tests {" + tail)
edit(d/"Painter.swift",
 ("    func again(_ seconds: Double) {\n", "    func again(_ seconds: Double) {\n        loom_why(1, seconds)\n"),
 ("        carry.begin(at: time, changes: animations.isChanging, if: carries)\n", '''        carry.begin(at: time, changes: animations.isChanging, if: carries)
        whyNot()
'''),
 ("    private var carries: Bool {\n", '''    private func whyNot() {
        let all: [(String, Bool)] = [("mayCarry", mayCarry), ("calm", isCalm), ("swells", swells.isEmpty), ("glass", externalGlassPresses.isEmpty), ("ripples", ripples.isEmpty), ("shakes", shakes.isEmpty), ("bodies", bodies == nil), ("flights", flights == nil), ("transitions", transitions.isEmpty), ("raised", !holdsRaised), ("content", !holdsContent), ("between", !isBetweenFrames), ("presented", presented.isEmpty), ("exactFrames", exactFrames.isEmpty), ("blend", !usesBlend), ("reduces", !reducesMotion), ("fixture", !isFixture), ("onlyFlies", animations.onlyFlies), ("game", game == nil), ("confetti", confetti == nil), ("letters", physicsLetters == nil), ("carriedRow", carriedRow == nil)]
        fputs("WHY begin: open \\(carry.isOpen) changing \\(animations.isChanging) missing \\(all.filter { !$0.1 }.map(\\.0).joined(separator: ","))\\n", stderr)
    }

    private var carries: Bool {
'''))
edit(d/"SceneCarry.swift",
 ("final class SceneCarry {\n", '@_silgen_name("loom_why") func loom_why(_ kind: UInt32, _ value: Double)\n\nfinal class SceneCarry {\n'),
 ("    func halt() {\n        guard isOpen else { return }\n", "    func halt() {\n        guard isOpen else { return }\n        loom_why(3, 0)\n"),
 ("        flies = true\n        return true\n", "        flies = true\n        return true\n"))
