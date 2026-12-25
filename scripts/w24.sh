. ~/kit/env.sh; W=14f8bdbd; until grep -q '^rc done' $R/log/w22.log; do sleep 2; done
git -C $R/tree-w20 checkout -q -f --detach $W; bash ~/kit/plain.sh tree-w20 > $R/log/plain-w24.log 2>&1; mkdir -p $R/lib-w24; cp $R/lib-tree-w20/libloom_gpui.so $R/lib-w24/; cp $R/lib-w24/libloom_gpui.so $R/lib-plain/
cd $R/tree-test; git checkout -q -f --detach $W
sed -i 's#^        XCTAssertGreaterThanOrEqual(painted.painted - carried.painted, least, name)#        fputs("C moved \\(painted.painted - carried.painted) of \\(painted.painted), wanted \\(least): \\(name.prefix(60))\\n", stderr)\n&#' Devkit/desktop/Tests/LoomDesktopTests/SceneCarryTests.swift
bash ~/kit/dbg.sh w24 > $R/log/dbg-w24.log 2>&1; cp Devkit/desktop/.build/debug/LoomDesktop $R/bundle-w24/; echo compiled
bash ~/kit/carrytests.sh w24first $R/bundle-w24 $R/lib-w24 SceneCarryTests 2 'BetweenTwoFrames|BroughtTheirTilesIn' > $R/log/ct-w24first.log 2>&1; echo first done
bash ~/kit/carrytests.sh w24 $R/bundle-w24 $R/lib-w24 SceneCarryTests 2 > $R/log/ct-w24.log 2>&1; echo carry done
bash ~/kit/cargotest.sh > $R/log/cargotest24.log 2>&1
bash ~/kit/suite2.sh $R/bundle-w24 $R/lib-w24 w24 2 > $R/log/suite-w24.log 2>&1
cd $R/tree-test; swift build --build-tests -Xswiftc -gnone > $R/log/root-build.log 2>&1; tail -n1 $R/log/root-build.log
b=$(ls -d .build/debug/*PackageTests.xctest | head -1); $b LoomCoreTests.RuntimeTests > $R/log/root-runtime.log 2>&1; $b -l 2>/dev/null | grep '^LoomCoreTests' | sed 's/\/.*//' | sort | uniq -c | grep -i runtime; grep -E 'error:|Executed' $R/log/root-runtime.log | sort -u | tail -5; echo rc done
