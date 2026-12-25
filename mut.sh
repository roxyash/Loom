export LOOM_HOST_LIBRARY=$HOME/r/lib-clean VK_ICD_FILENAMES=$(ls /usr/share/vulkan/icd.d/lvp_icd*.json); cd ~/r/clean/Devkit/desktop; X=$(ls -d .build/debug/*.xctest); L=~/verify/mut; mkdir -p $L
one() { MUT=$1 timeout 300 $X LoomDesktopTests.RowReplayTests/$2 > $L/$1-$2.log 2>&1; echo "MUT=$1 $2 rc $? failed steps: $(grep -c 'error:' $L/$1-$2.log)"; }
export -f one; export X L
for t in testTransitionsUnderClippedAndBlendedParentsLookLikePaintedOnes testTransitionsInAScrollViewLookLikePaintedOnes testTransitionsInsideRowsLookLikePaintedOnes testTransitionsUnderAStickyHeaderLookLikePaintedOnes testAStripWithTransitionsLeavesTheListBelowReplayed; do for m in m l p h o s; do echo $m $t; done; done | xargs -P 4 -L1 bash -c 'one "$0" "$1"'
