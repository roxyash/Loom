# t.sh FILTER : incremental debug build of tree-test and one filter
. ~/kit/env.sh; cd $R/tree-test/Devkit/desktop; export LOOM_HOST_LIBRARY=$R/lib-plain LD_LIBRARY_PATH=$R/lib-plain
swift build --build-tests -Xswiftc -gnone > $R/log/inc.log 2>&1 || { grep -E ' error:' $R/log/inc.log | sort -u | head -20; exit 1; }
.build/debug/LoomDesktopPackageTests.xctest "$1" > $R/log/t.log 2>&1; echo rc $?; grep -E 'error:' $R/log/t.log | cut -c1-${W:-400} | head -${N:-8}; grep -c 'error:' $R/log/t.log; grep Executed $R/log/t.log | tail -1
