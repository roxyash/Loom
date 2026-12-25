. ~/kit/env.sh; bash ~/kit/plain.sh tree-w20 > $R/log/plain-w22.log 2>&1; mkdir -p $R/lib-w22 $R/lib-mut22; cp $R/lib-tree-w20/libloom_gpui.so $R/lib-w22/; cp $R/lib-w22/libloom_gpui.so $R/lib-plain/
cd $R/tree-test; git checkout -q -f --detach $(git -C $R/tree-w20 rev-parse HEAD); bash ~/kit/dbg.sh w22 > $R/log/dbg-w22.log 2>&1; cp Devkit/desktop/.build/debug/LoomDesktop $R/bundle-w22/; echo compiled
(bash ~/kit/carrytests.sh w22awaited $R/bundle-w22 $R/lib-w22 SceneCarryTests 1 StillAwaited > $R/log/ct-w22awaited.log 2>&1; echo awaited done; bash ~/kit/carrytests.sh w22 $R/bundle-w22 $R/lib-w22 SceneCarryTests 2 > $R/log/ct-w22.log 2>&1; echo carry done) &
cd $R/tree-trace; git checkout -q -f --detach $(git -C $R/tree-w20 rev-parse HEAD); python3 -I ~/kit/mut22.py $R/tree-trace || exit 1
bash ~/kit/plain.sh tree-trace > $R/log/plain-mut22.log 2>&1; cp $R/lib-tree-trace/libloom_gpui.so $R/lib-mut22/
cd $R/tree-test; for f in Sources/LoomDesktop/RowReplay.swift Tests/LoomDesktopTests/SceneCarryTests.swift; do cp $R/tree-trace/Devkit/desktop/$f Devkit/desktop/$f; done; bash ~/kit/dbg.sh mut22 > $R/log/dbg-mut22.log 2>&1
export LD_LIBRARY_PATH=$R/lib-mut22 VK_ICD_FILENAMES=$(ls /usr/share/vulkan/icd.d/lvp_icd*.json | head -1); cd Devkit/desktop; mkdir -p $R/mut22
one() { IFS=: read -r m t <<< "$1"; f=$R/mut22/$m-$t.log; CARRY_OUT=$R/mut22 CARRY_MUT=$m $R/bundle-mut22/LoomDesktopPackageTests.xctest LoomDesktopTests.SceneCarryTests/$t > $f 2>&1; echo "out '$m' $t: $(grep Executed $f | tail -1 | grep -oE 'with.*unexp')"; grep -E 'error:|^C moved' $f | sed -E 's/.*error: [^:]* : //; s/^/      /' | cut -c1-200; }
export -f one; X=testATextOfAnotherSizeInAPressedTileIsShown Y=testAPartOfAPressedTileThatLeftTheWindowDoesNotFlyOnWhenItComesBack
printf '%s\n' none:$X still:$X none:$Y cull:$Y none:testAPhotoThatIsStillAwaitedWhenAWheelBringsItsTileInIsShown | xargs -P 2 -I{} bash -c 'x=$(one {}); echo "$x"' > $R/log/mutrun22.log; wait; echo swift done
cd $R/tree-trace/Devkit/gpui; export CARGO_TARGET_DIR=$R/target-test CARGO_PROFILE_DEV_DEBUG=0 CARGO_PROFILE_TEST_DEBUG=0
for m in none still gapphotos; do echo "== rust $m"; CARRY_MUT=$m cargo test --lib --locked --features capture $([ $m = none ] || echo stage::) 2>&1 | grep -E '^test result|\.\.\. FAILED'; done >> $R/log/mutrun22.log; echo rc done
