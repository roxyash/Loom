. ~/kit/env.sh; W=6f11c377
bash ~/kit/plain.sh tree-w5 > $R/log/plain-w18.log 2>&1; mkdir -p $R/lib-w18; cp $R/lib-tree-w5/libloom_gpui.so $R/lib-w18/; cp $R/lib-w18/libloom_gpui.so $R/lib-plain/
cd $R/tree-test; git checkout -q -f --detach $W; bash ~/kit/dbg.sh w18 > $R/log/dbg-w18.log 2>&1; cp Devkit/desktop/.build/debug/LoomDesktop $R/bundle-w18/; echo compiled
bash ~/kit/carrytests.sh w18press $R/bundle-w18 $R/lib-w18 SceneCarryTests 3 'PressedTile|Tap|CannotBeKept|NotDrawnOutside' > $R/log/ct-w18press.log 2>&1; echo first done
bash ~/kit/carrytests.sh w18 $R/bundle-w18 $R/lib-w18 SceneCarryTests 3 > $R/log/ct-w18.log 2>&1; echo carry done
bash ~/kit/suite2.sh $R/bundle-w18 $R/lib-w18 w18 2 > $R/log/suite-w18.log 2>&1; echo rc done
