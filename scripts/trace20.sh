. ~/kit/env.sh; until grep -q '^all done' $R/log/mutrun20.log; do sleep 2; done
cd $R/tree-trace; git checkout -q -f --detach dc387e29; python3 -I ~/kit/trace15.py $R/tree-trace || exit 1
python3 -I - <<'P'
import os
p=os.path.expanduser("~/r/tree-trace/Devkit/desktop/Sources/LoomDesktop/SceneCarry.swift"); s=open(p).read()
def put(a,b):
    global s; assert s.count(a)==1,a; s=s.replace(a,b)
put("built.allSatisfy({ Self.holds($0.rows, $0.span) }) else { return false }","built.allSatisfy({ Self.holds($0.rows, $0.span) }) else { fputs(\"T refuse height was \\(content.height) is \\(scroll.contentSize.height) offset kept \\(scroll.scrollOffset == offset)\\n\", stderr); return false }")
put("            guard rows.children.count == count + met else { return false }","            guard rows.children.count == count + met else { fputs(\"T refuse rows let go\\n\", stderr); return false }")
put("            guard part != .max else { return false }","            guard part != .max else { fputs(\"T refuse repaint\\n\", stderr); return false }")
open(p,"w").write(s)
p=os.path.expanduser("~/r/tree-trace/Devkit/desktop/Tests/LoomDesktopTests/SceneCarryTests.swift"); s=open(p).read()
put("        for step in steps {\n            (carried, painted)","        for step in steps.upperBound...steps.upperBound {\n            fputs(\"T case \\(name) steps \\(step)\\n\", stderr)\n            (carried, painted)")
open(p,"w").write(s)
P
cd $R/tree-test; for f in Sources/LoomDesktop/Screen.swift Sources/LoomDesktop/Painter.swift Sources/LoomDesktop/SceneCarry.swift Tests/LoomDesktopTests/SceneCarryTests.swift; do cp $R/tree-trace/Devkit/desktop/$f Devkit/desktop/$f; done; bash ~/kit/dbg.sh trace20 > $R/log/dbg-trace20.log 2>&1
bash ~/kit/plain.sh tree-trace > $R/log/plain-trace20.log 2>&1; mkdir -p $R/tr20; export LD_LIBRARY_PATH=$R/lib-tree-trace VK_ICD_FILENAMES=$(ls /usr/share/vulkan/icd.d/lvp_icd*.json | head -1); cd Devkit/desktop
for t in testAWheelDuringAZoomMovesTheKeptScene testAWheelDuringAZoomAsksForThePhotosOfTheTilesItKeepsInside testAPointerThatOnlyChangesTheCursorDuringAZoomAsksForNoFrame; do $R/bundle-trace20/LoomDesktopPackageTests.xctest LoomDesktopTests.SceneCarryTests/$t > $R/tr20/$t.log 2>&1; done; echo rc done
