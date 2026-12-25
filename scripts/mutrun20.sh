. ~/kit/env.sh; until grep -q '^rc done' $R/log/w20t.log; do sleep 2; done
cd $R/tree-trace; git checkout -q -f --detach dc387e29; python3 -I ~/kit/mut20.py $R/tree-trace || exit 1
(cd $R/tree-test; for f in Sources/LoomDesktop/Screen.swift Sources/LoomDesktop/Painter.swift Tests/LoomDesktopTests/SceneCarryTests.swift; do cp $R/tree-trace/Devkit/desktop/$f Devkit/desktop/$f; done; bash ~/kit/dbg.sh mut20 > $R/log/dbg-mut20.log 2>&1)
mkdir -p $R/lib-mut20; bash ~/kit/plain.sh tree-trace > $R/log/plain-mut20.log 2>&1; cp $R/lib-tree-trace/libloom_gpui.so $R/lib-mut20/; tail -n1 $R/log/dbg-mut20.log $R/log/plain-mut20.log
export LD_LIBRARY_PATH=$R/lib-mut20 VK_ICD_FILENAMES=$(ls /usr/share/vulkan/icd.d/lvp_icd*.json | head -1); cd $R/tree-test/Devkit/desktop; mkdir -p $R/mut20
one() { IFS=: read -r m t <<< "$1"; f=$R/mut20/$m-$t.log; CARRY_MUT=$m $R/bundle-mut20/LoomDesktopPackageTests.xctest LoomDesktopTests.SceneCarryTests/$t > $f 2>&1; echo "out '$m' $t: $(grep Executed $f | tail -1 | grep -oE 'with.*unexp')"; grep -E 'error:|^C moved' $f | sed -E 's/.*error: [^:]* : //; s/^/      /' | cut -c1-200; }
export -f one; A=testAWheelDuringAZoomAsksForThePhotosOfTheTilesItKeepsInside W=testAWheelDuringAZoomMovesTheKeptScene C=testAPointerThatOnlyChangesTheCursorDuringAZoomAsksForNoFrame
{ for m in none clip seat alone photostep; do echo $m:$A; echo $m:$W; done; echo none:$C; echo cursor:$C; } | xargs -P 3 -I{} bash -c 'x=$(one {}); echo "$x"'; echo swift done
cd $R/tree-trace/Devkit/gpui; export CARGO_TARGET_DIR=$R/target-test CARGO_PROFILE_DEV_DEBUG=0 CARGO_PROFILE_TEST_DEBUG=0
for m in none clip seat alone; do echo "== rust $m"; CARRY_MUT=$m cargo test --lib --locked --features capture stage:: 2>&1 | grep -E '^test result|\.\.\. FAILED'; done; echo all done
