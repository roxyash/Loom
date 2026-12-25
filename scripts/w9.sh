. ~/kit/env.sh; bash ~/kit/plain.sh tree-w5 > $R/log/plain-w9.log 2>&1; mkdir -p $R/lib-w9; cp $R/lib-tree-w5/libloom_gpui.so $R/lib-w9/; cp $R/lib-w9/libloom_gpui.so $R/lib-plain/
cd $R/tree-test; git checkout -q -f --detach 34ec8498; bash ~/kit/dbg.sh w9 > $R/log/dbg-w9.log 2>&1
bash ~/kit/carrytests.sh w9 $R/bundle-w9 $R/lib-w9 SceneCarryTests 3 > $R/log/ct-w9.log 2>&1 &
bash ~/kit/plain.sh tree-trace > $R/log/plain-mut9.log 2>&1
cp $R/chk/Devkit/desktop/Sources/LoomDesktop/Painter.swift $R/tree-test/Devkit/desktop/Sources/LoomDesktop/; cp $R/chk/Devkit/desktop/Tests/LoomDesktopTests/SceneCarryTests.swift $R/tree-test/Devkit/desktop/Tests/LoomDesktopTests/
bash ~/kit/dbg.sh mut9 > $R/log/dbg-mut9.log 2>&1; wait; echo rc done
