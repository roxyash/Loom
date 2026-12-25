"""why10.py TREE : throwaway log for check-wheel-10, why the kept scene was refused in every step (after prepare's mark and shots)"""
import sys,pathlib
t=pathlib.Path(sys.argv[1]); g=t/"Devkit/gpui/src/desktop"; d=t/"Devkit/desktop/Sources/LoomDesktop"
def edit(path,*pairs):
    s=path.read_text()
    for a,b in pairs:
        assert s.count(a)==1,(path.name,s.count(a),a); s=s.replace(a,b)
    path.write_text(s)
if (g/"shots.rs").exists():
    edit(g/"window.rs",
    ("    if ASKED.get() || PENDING.with_borrow(|p| p.redraw) || PACED",'    eprintln!("WHY tick {} asked {} redraw {} paced {}", { WHY_TICK.set(WHY_TICK.get() + 1); time * 120. - 30. }, ASKED.get(), PENDING.with_borrow(|p| p.redraw), PACED.get().is_some_and(|due| time >= due));\n    if ASKED.get() || PENDING.with_borrow(|p| p.redraw) || PACED'),
    ("fn carried_frame(","thread_local! { static WHY_TICK: Cell<i32> = const { Cell::new(0) }; }\n\nfn carried_frame("),
    ("    let carried = stage::carry::carried(time)?;\n",'    let carried = stage::carry::carried(time);\n    if carried.is_none() { eprintln!("WHY carried none"); }\n    let carried = carried?;\n'),
    ("    let scene = carried.into_scene()?;\n",'    let scene = carried.into_scene();\n    if scene.is_none() { eprintln!("WHY scene none"); }\n    let scene = scene?;\n    eprintln!("WHY moved");\n'),
    ("    let is_arrival = ARRIVED.take() == Some(true);\n",'    let is_arrival = ARRIVED.take() == Some(true);\n    eprintln!("WHY redraw arrival {is_arrival}");\n'))
    edit(g/"stage/carry.rs",
    ("            if returns || spot.inside && part.place.snaps && spot.sides != part.spot.sides {\n",'            if returns || spot.inside && part.place.snaps && spot.sides != part.spot.sides {\n                eprintln!("WHY follow: returns {returns} snaps {} at {:?}", part.place.snaps, spot.sides);\n'),
    ("    if !pass(time) {\n        return None;",'    if !pass(time) {\n        eprintln!("WHY pass refused");\n        return None;'),
    ("        if carried.is_none() {\n            s.carry.lose();",'        if carried.is_none() {\n            eprintln!("WHY moved none");\n            s.carry.lose();'),
    ("    let calls = stage(|s| s.carry.calls.filter(",'    stage(|s| eprintln!("WHY kept {} until over {}", s.carry.kept.is_some(), time >= s.carry.until - EARLY));\n    let calls = stage(|s| s.carry.calls.filter('))
s=(d/"SceneCarry.swift").read_text(); i=s.index("    func passes(at time: Double)"); j=s.index("\n    }\n",i)
print(s[i:j])
