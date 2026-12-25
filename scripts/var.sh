# var.sh TAG FILTER : builds ~/r/tree-var at the path of tree-test (own mount namespace, so the incremental build holds) and runs one filter
exec unshare -m bash -c '
mount --make-rprivate /; mount --bind ~/r/tree-var ~/r/tree-test
. ~/kit/env.sh; cd $R/tree-test/Devkit/desktop; export LOOM_HOST_LIBRARY=$R/lib-plain LD_LIBRARY_PATH=$R/lib-plain LAND_TRACE=$R/land-$1.txt
nice -n 5 swift build --build-tests -Xswiftc -gnone > $R/log/var-$1.log 2>&1 || { grep -E " error:" $R/log/var-$1.log | sort -u | head -20; exit 1; }
for f in $2; do .build/debug/LoomDesktopPackageTests.xctest "$f" > $R/log/run-$1-${f##*.}.log 2>&1; echo "$1 $f rc $?"; grep -E "error:" $R/log/run-$1-${f##*.}.log | cut -c1-300 | head -8; grep Executed $R/log/run-$1-${f##*.}.log | tail -1; done; date +%T' _ "$@"
