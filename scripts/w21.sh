. ~/kit/env.sh; W=b51c5128
(bash ~/kit/plain.sh tree-w20; mkdir -p $R/lib-w21; cp $R/lib-tree-w20/libloom_gpui.so $R/lib-w21/; cp $R/lib-w21/libloom_gpui.so $R/lib-plain/) > $R/log/plain-w21.log 2>&1
cd $R/tree-test; git checkout -q -f --detach $W; bash ~/kit/dbg.sh w21 > $R/log/dbg-w21.log 2>&1; cp Devkit/desktop/.build/debug/LoomDesktop $R/bundle-w21/; echo compiled
sed -i 's#^        XCTAssertGreaterThanOrEqual(painted.painted - carried.painted, least, name)#        fputs("C moved \\(painted.painted - carried.painted) of \\(painted.painted), wanted \\(least): \\(name.prefix(60))\\n", stderr)\n&#' Devkit/desktop/Tests/LoomDesktopTests/SceneCarryTests.swift
bash ~/kit/dbg.sh w21c > $R/log/dbg-w21c.log 2>&1
bash ~/kit/carrytests.sh w21anim $R/bundle-w21 $R/lib-w21 AnimationTests 1 InEveryKindOfMotion > $R/log/ct-w21anim1.log 2>&1
(export LD_LIBRARY_PATH=$R/lib-w21; cd Devkit/desktop; $R/bundle-w21/LoomDesktopPackageTests.xctest LoomDesktopTests.AnimationTests > $R/log/anim-w21.log 2>&1) &
bash ~/kit/carrytests.sh w21 $R/bundle-w21c $R/lib-w21 SceneCarryTests 2 > $R/log/ct-w21.log 2>&1; wait; echo carry done
bash ~/kit/suite2.sh $R/bundle-w21 $R/lib-w21 w21 2 > $R/log/suite-w21.log 2>&1; echo rc done
