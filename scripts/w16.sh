. ~/kit/env.sh; W=06ad1ba8; until grep -q '^rc done' $R/log/w15.log; do sleep 2; done
git -C $R/tree-w5 checkout -q -f --detach $W; mkdir -p $R/lib-w16; cp $R/lib-w15/libloom_gpui.so $R/lib-w16/; cp $R/lib-w16/libloom_gpui.so $R/lib-plain/
cd $R/tree-test; git checkout -q -f --detach $W; bash ~/kit/dbg.sh w16 > $R/log/dbg-w16.log 2>&1; cp .build/debug/LoomDesktop $R/bundle-w16/ 2>/dev/null || cp Devkit/desktop/.build/debug/LoomDesktop $R/bundle-w16/
bash ~/kit/carrytests.sh w16first $R/bundle-w16 $R/lib-w16 SceneCarryTests 1 NotDrawnOutside > $R/log/ct-w16first.log 2>&1
sed -i 's/        if time != now { (time, animations.stepTime) = (now, now) }/        if ProcessInfo.processInfo.environment["CARRY_MUT"] != "clock", time != now { (time, animations.stepTime) = (now, now) }/' Devkit/desktop/Sources/LoomDesktop/Painter.swift; git diff --stat
bash ~/kit/dbg.sh mut16 > $R/log/dbg-mut16.log 2>&1
CARRY_MUT=clock bash ~/kit/carrytests.sh w16clock $R/bundle-mut16 $R/lib-w16 SceneCarryTests 1 NotDrawnOutside > $R/log/ct-w16clock.log 2>&1; echo first done
bash ~/kit/carrytests.sh w16 $R/bundle-w16 $R/lib-w16 SceneCarryTests 2 > $R/log/ct-w16.log 2>&1
bash ~/kit/suite2.sh $R/bundle-w16 $R/lib-w16 w16 2 > $R/log/suite-w16.log 2>&1; echo rc done
