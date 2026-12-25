. ~/kit/env.sh; W=c888aafc
bash ~/kit/plain.sh tree-w5 > $R/log/plain-w10.log 2>&1; mkdir -p $R/lib-w10; cp $R/lib-tree-w5/libloom_gpui.so $R/lib-w10/; cp $R/lib-w10/libloom_gpui.so $R/lib-plain/
cd $R/tree-test; git checkout -q -f --detach $W; bash ~/kit/dbg.sh w10 > $R/log/dbg-w10.log 2>&1
bash ~/kit/carrytests.sh w10 $R/bundle-w10 $R/lib-w10 SceneCarryTests 3 > $R/log/ct-w10.log 2>&1 &
until grep -q '^rc done' $R/log/cargomut9.log; do sleep 1; done
cd $R/tree-trace; git checkout -q -f --detach $W; sed -i 's/    let is_arrival = ARRIVED.take() == Some(true);/    let is_arrival = ARRIVED.take() == Some(true) || true;/' Devkit/gpui/src/desktop/window.rs; git diff --stat
bash ~/kit/plain.sh tree-trace > $R/log/plain-mut10.log 2>&1
bash ~/kit/cargotest.sh > $R/log/cargotest10.log 2>&1
wait
bash ~/kit/carrytests.sh mut10 $R/bundle-w10 $R/lib-tree-trace SceneCarryTests 2 'ThatComesWith' > $R/log/ct-mut10.log 2>&1
echo rc done
