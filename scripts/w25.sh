. ~/kit/env.sh; bash ~/kit/plain.sh tree-w20 > $R/log/plain-w25.log 2>&1; mkdir -p $R/lib-w25; cp $R/lib-tree-w20/libloom_gpui.so $R/lib-w25/; cp $R/lib-w25/libloom_gpui.so $R/lib-plain/
cd $R/tree-test; git checkout -q -f --detach $(git -C $R/tree-w20 rev-parse HEAD)
sed -i 's#^        XCTAssertGreaterThanOrEqual(painted.painted - carried.painted, least, name)#        fputs("C moved \\(painted.painted - carried.painted) of \\(painted.painted), wanted \\(least): \\(name.prefix(60))\\n", stderr)\n&#' Devkit/desktop/Tests/LoomDesktopTests/SceneCarryTests.swift
sed -i 's/carry.newRows.allSatisfy(contentEndsOutside)/carry.newRows.allSatisfy(ProcessInfo.processInfo.environment["CARRY_MUT"] == "row" ? endsOutside : contentEndsOutside)/; s/    var awaitsFlights: Bool { runtime.awaitsAnimation ||/    var awaitsFlights: Bool { ProcessInfo.processInfo.environment["CARRY_MUT"] != "awaits" \&\& runtime.awaitsAnimation ||/' Devkit/desktop/Sources/LoomDesktop/Painter.swift Devkit/desktop/Sources/LoomDesktop/SceneCarry.swift; git diff --stat
bash ~/kit/dbg.sh w25 > $R/log/dbg-w25.log 2>&1; cp Devkit/desktop/.build/debug/LoomDesktop $R/bundle-w25/; echo compiled
T=testRowsWithATransitionThatAWheelBuildsDuringAZoomEnterInTheSameStep C=testAZoomThatAClickStartsBetweenTwoFramesMovesFromItsSecondFrameOn
for x in none:$T row:$T none:$C awaits:$C; do IFS=: read -r m t <<< $x; echo "== $m"; CARRY_MUT=$m bash ~/kit/carrytests.sh w25-$m-${t:0:12} $R/bundle-w25 $R/lib-w25 SceneCarryTests 1 $t; grep -h '^C moved' $R/carrytests/w25-$m-${t:0:12}/*.log; done; echo first done
bash ~/kit/carrytests.sh w25 $R/bundle-w25 $R/lib-w25 SceneCarryTests 3 > $R/log/ct-w25.log 2>&1; echo carry done
bash ~/kit/cargotest.sh > $R/log/cargotest25.log 2>&1
bash ~/kit/suite2.sh $R/bundle-w25 $R/lib-w25 w25 2 > $R/log/suite-w25.log 2>&1
cd $R/tree-test; swift build --build-tests -Xswiftc -gnone > $R/log/root-build.log 2>&1; tail -n1 $R/log/root-build.log
b=$(ls -d .build/debug/*PackageTests.xctest | head -1); $b -l 2>/dev/null | grep '/' > $R/log/root-list; c=$(grep '^LoomCoreTests' $R/log/root-list | sed 's/\/.*//' | sort -u | grep -iE 'runtime'); echo $c
for x in $c; do $b $x 2>&1 | grep -E 'error:|Executed' | sort -u | tail -4; done; echo rc done
