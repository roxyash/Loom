# dbuild.sh TREE LIB NAME : debug build of Devkit/desktop with all tests, bundle to $R/bundle-NAME
. ~/kit/env.sh; cd $R/$1/Devkit/desktop; export LOOM_HOST_LIBRARY=$R/lib-$2
swift build --build-tests -Xswiftc -gnone > $R/log/dbuild-$3.log 2>&1; rc=$?; mkdir -p $R/bundle-$3; [ $rc = 0 ] && { rm -rf $R/bundle-$3/*; cp .build/debug/LoomDesktopPackageTests.xctest $R/bundle-$3/; cp -r .build/debug/*.resources $R/bundle-$3/; [ -e .build/debug/LoomDesktop ] && cp .build/debug/LoomDesktop $R/bundle-$3/; }
grep -E ' error:' $R/log/dbuild-$3.log | sort -u | head -20; tail -1 $R/log/dbuild-$3.log; echo rc $rc $(date +%T)
