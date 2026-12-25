. ~/kit/env.sh; W=4e6ab970
bash ~/kit/plain.sh tree-w5 > $R/log/plain-w13.log 2>&1; mkdir -p $R/lib-w13; cp $R/lib-tree-w5/libloom_gpui.so $R/lib-w13/; cp $R/lib-w13/libloom_gpui.so $R/lib-plain/
cd $R/tree-test; git checkout -q -f --detach $W; bash ~/kit/dbg.sh w13 > $R/log/dbg-w13.log 2>&1
bash ~/kit/carrytests.sh w13 $R/bundle-w13 $R/lib-w13 SceneCarryTests 2 > $R/log/ct-w13.log 2>&1 &
bash ~/kit/plain.sh tree-trace > $R/log/plain-mut13.log 2>&1
for f in Sources/LoomDesktop/Painter.swift Sources/LoomDesktop/SceneCarry.swift Tests/LoomDesktopTests/SceneCarryTests.swift; do cp $R/tree-trace/Devkit/desktop/$f $R/tree-test/Devkit/desktop/$f; done
bash ~/kit/dbg.sh mut13 > $R/log/dbg-mut13.log 2>&1; bash ~/kit/cargotest.sh > $R/log/cargotest13.log 2>&1; wait; echo rc done
