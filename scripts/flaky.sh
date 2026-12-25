# flaky.sh FILTER RUNS : RUNS runs, four at a time, next to whatever else runs
. ~/kit/env.sh; cd $R/tree-test/Devkit/desktop; export LD_LIBRARY_PATH=$R/lib-plain
seq $2 | xargs -P 4 -I{} sh -c ".build/debug/LoomDesktopPackageTests.xctest $1 2>&1 | grep Executed | tail -1 | grep -o 'with [0-9]* failure'" | sort | uniq -c
