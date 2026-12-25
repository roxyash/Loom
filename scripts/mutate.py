import sys, subprocess, os
root = os.path.expanduser("~/r/tree-test/Devkit/desktop/Sources/LoomDesktop/")
M = {
 "shadow": ("Animations.swift", "look.shadow == nil, s.pathData.isEmpty,", "s.pathData.isEmpty,"),
 "path": ("Animations.swift", "s.pathData.isEmpty, s.borderSides.isNull,", "s.borderSides.isNull,"),
 "sides": ("Animations.swift", "s.pathData.isEmpty, s.borderSides.isNull,", "s.pathData.isEmpty,"),
 "svg": ("Animations.swift", ", e.kind != .svg {", " {"),
 "opacity": ("Animations.swift", "(max(0, min(1, look.opacity)), max(0, look.border))", "(look.opacity, max(0, look.border))"),
 "border": ("Animations.swift", "(max(0, min(1, look.opacity)), max(0, look.border))", "(max(0, min(1, look.opacity)), look.border)"),
 "radii": ("Animations.swift", "            let dressing = motion.radii.running\n", "            out.radii = look.radii\n            let dressing = motion.radii.running\n"),
 "kept": ("Animations.swift", "motion.kept = dressing ? nil : (rest, KeptLook(out))\n            return", "motion.kept = (rest, KeptLook(out))\n            return"),
 "latest": ("Animations.swift", " { didSet { latest = nil } }", ""),
 "parent": ("Painter.swift", "if isParentShown { animations.leave", "if isParentShown || true { animations.leave"),
 "sameparent": ("Painter.swift", "if above !== parent {", "if parent == nil {"),
 "own": ("Painter.swift", "for place in update.places where isOwnShown(place.element) {", "for place in update.places where place.element.renderObject != nil {"),
}
for name in sys.argv[2:]:
    f, a, b = M[name]; p = root + f; s = open(p).read(); assert s.count(a) == 1, name
    open(p, "w").write(s.replace(a, b))
    try: out = subprocess.run(["bash", os.path.expanduser("~/kit/t.sh"), sys.argv[1]], capture_output=True, text=True, env={**os.environ, "W": "230", "N": "3"}).stdout
    finally: open(p, "w").write(s)
    print("=== without", name, "\n" + out, flush=True)
