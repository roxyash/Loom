. ~/kit/env.sh; cd $R/tree-test/Devkit/desktop; mkdir -p $R/log/carry; rm -f $R/log/carry/*.now
grep -o "func test[A-Za-z0-9]*" Tests/LoomDesktopTests/SceneCarryTests.swift | cut -c6- | xargs -P${1:-2} -I{} sh -c "LD_LIBRARY_PATH=$R/lib-plain .build/debug/LoomDesktopPackageTests.xctest LoomDesktopTests.SceneCarryTests/{} > $R/log/carry/{}.now 2>&1; echo {} rc \$?"
grep -h "error:" $R/log/carry/*.now | sed 's/.*error: //' | cut -c1-260
