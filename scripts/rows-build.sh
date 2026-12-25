# rows-build.sh NAME : debug tests of tree-fix as they stand, bundle to bundle-NAME
. ~/kit/env.sh; bash ~/kit/debug.sh fix $R/lib-main > $R/log/build.out; grep -E ' error:' $R/log/debug-fix.log | head; grep -q 'Build complete' $R/log/build.out || exit 1
mkdir -p $R/bundle-$1; cp -r $R/tree-fix/Devkit/desktop/.build/debug/*.xctest $R/tree-fix/Devkit/desktop/.build/debug/*.resources $R/tree-fix/Devkit/desktop/.build/debug/LoomDesktop $R/bundle-$1/
