# bundles.sh : debug test bundles of the branches, one after the other in tree-suite, kept as NAME.xctest beside each other
. ~/kit/env.sh; cd $R/tree-suite; b=Devkit/desktop/.build/debug; [ -e $b/main.xctest ] || cp $b/LoomDesktopPackageTests.xctest $b/main.xctest
for n in search again all; do git checkout -q check-ready-$n -- Devkit/desktop; bash ~/kit/debug.sh tree-suite; tail -n 1 $R/log/debug-tree-suite.log; grep " error:" $R/log/debug-tree-suite.log | sort -u | head -5; cp $b/LoomDesktopPackageTests.xctest $b/$n.xctest; done; echo BUNDLES
