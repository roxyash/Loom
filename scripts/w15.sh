. ~/kit/env.sh; W=ffe6a0de; until grep -q '^rc done' $R/log/w13.log && grep -q '^rc done' $R/log/mutrun13.log; do sleep 2; done
git -C $R/tree-w5 checkout -q -f --detach $W; bash ~/kit/plain.sh tree-w5 > $R/log/plain-w15.log 2>&1; mkdir -p $R/lib-w15; cp $R/lib-tree-w5/libloom_gpui.so $R/lib-w15/; cp $R/lib-w15/libloom_gpui.so $R/lib-plain/
cd $R/tree-test; git checkout -q -f --detach $W; bash ~/kit/dbg.sh w15 > $R/log/dbg-w15.log 2>&1
bash ~/kit/carrytests.sh w15 $R/bundle-w15 $R/lib-w15 SceneCarryTests 2 > $R/log/ct-w15.log 2>&1 &
git -C $R/tree-trace checkout -q -f --detach $W; cp -r $R/t15/Devkit $R/tree-trace/; bash ~/kit/plain.sh tree-trace > $R/log/plain-mut15.log 2>&1
cp -r $R/t15/Devkit/desktop $R/tree-test/Devkit/; bash ~/kit/dbg.sh mut15 > $R/log/dbg-mut15.log 2>&1
bash ~/kit/cargotest.sh > $R/log/cargotest15.log 2>&1; wait; echo rc done
