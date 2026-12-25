export LOOM_HOST_LIBRARY=$HOME/r/lib-clean VK_ICD_FILENAMES=$(ls /usr/share/vulkan/icd.d/lvp_icd*.json); cd ~/r/clean/Devkit/desktop; export X=$(ls -d .build/debug/*.xctest) L=~/verify/guard; mkdir -p $L
one() { MUT=$1 timeout 600 $X LoomDesktopTests.$2 > $L/$1-$2.log 2>&1; echo "MUT=$1 $2 rc $? $(grep Executed $L/$1-$2.log | tail -n1 | grep -oE 'Executed.*failures?') | $(grep -oE "[A-Za-z]+\.test[A-Za-z]+ :" $L/$1-$2.log | sort | uniq -c | tr -s ' \n' ' ')"; }
export -f one
for m in x p g l c h o s z m; do for t in RowReplayTests TransitionTests MatchedGeometryTests PinnedHeaderTests ChildSwapTests OpeningRowsTests; do echo $m $t; done; done | xargs -P 4 -L1 bash -c 'one "$0" "$1"'
