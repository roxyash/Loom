. ~/kit/env.sh; W=8302b572; until grep -q '^rc done' $R/log/w18.log && grep -q '^all done' $R/log/mutrun18.log; do sleep 2; done
git -C $R/tree-w5 checkout -q -f --detach $W; bash ~/kit/plain.sh tree-w5 > $R/log/plain-w19.log 2>&1; mkdir -p $R/lib-w19; cp $R/lib-tree-w5/libloom_gpui.so $R/lib-w19/; cp $R/lib-w19/libloom_gpui.so $R/lib-plain/
cd $R/tree-test; git checkout -q -f --detach $W; bash ~/kit/dbg.sh w19 > $R/log/dbg-w19.log 2>&1; cp Devkit/desktop/.build/debug/LoomDesktop $R/bundle-w19/; echo compiled
bash ~/kit/carrytests.sh w19 $R/bundle-w19 $R/lib-w19 SceneCarryTests 3 > $R/log/ct-w19.log 2>&1
bash ~/kit/cargotest.sh > $R/log/cargotest19.log 2>&1; echo rc done
