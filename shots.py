"""shots.py WINDOW_RS MOD_RS : hooks of the picture tool into a tree, throwaway"""
import sys
w, m = sys.argv[1:3]
s = open(w).read()
def put(old, new):
    global s
    assert s.count(old) == 1, (old, s.count(old)); s = s.replace(old, new)
put("    let _stage = stages::enter(stages::Stage::Frame);\n    #[cfg(feature = \"capture\")]\n    if idles() {", "    #[cfg(feature = \"capture\")]\n    super::shots::tick(window);\n    let _stage = stages::enter(stages::Stage::Frame);\n    #[cfg(feature = \"capture\")]\n    if idles() {")
if "fn carried_frame(" in s:
    put("    let carried = stage::carry::carried(time)?;\n", "    #[cfg(feature = \"capture\")]\n    super::shots::note('c');\n    let carried = stage::carry::carried(time)?;\n")
    put("fn carried_frame(window: &mut Window, cx: &mut App) -> Option<stage::Scene> {\n", "fn carried_frame(window: &mut Window, cx: &mut App) -> Option<stage::Scene> {\n    #[cfg(feature = \"capture\")]\n    super::shots::note('a');\n")
    put("    loom_host_fly();\n    Some(scene)\n", "    loom_host_fly();\n    #[cfg(feature = \"capture\")]\n    super::shots::note('m');\n    Some(scene)\n")
else:
    put("    let drawn = surface::measure(w, h);\n", "    #[cfg(feature = \"capture\")]\n    super::shots::note('f');\n    let drawn = surface::measure(w, h);\n")
open(w, "w").write(s)
s = open(m).read(); put("mod access;\n", "mod access;\n#[cfg(feature = \"capture\")]\nmod shots;\n"); open(m, "w").write(s)
s = open(w).read(); put("ACTIVE.set(window.is_window_active());", "ACTIVE.set(window.is_window_active() || std::env::var_os(\"LOOM_SHOTS\").is_some());"); open(w, "w").write(s)
