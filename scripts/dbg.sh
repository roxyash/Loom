# dbg.sh NAME : incremental debug build of tree-test, bundle to bundle-NAME
. ~/kit/env.sh; cd $R/tree-test/Devkit/desktop; export LOOM_HOST_LIBRARY=$R/lib-plain
swift build --build-tests -Xswiftc -gnone; rc=$?; mkdir -p $R/bundle-$1; cp .build/debug/LoomDesktopPackageTests.xctest $R/bundle-$1/; cp -r .build/debug/*.resources $R/bundle-$1/; echo rc $rc $(date +%T)
