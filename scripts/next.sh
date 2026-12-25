# next.sh : f203fbb9 in tree-test, host library and Swift side by side, then link, five classes, complete suite
L=~/r/log; date +%T
bash ~/kit/rustplain.sh > $L/rust4.log 2>&1 & r=$!
bash ~/kit/debug.sh > $L/debug4a.log 2>&1; echo "swift with the old library: $(tail -n1 $L/debug4a.log)"
wait $r || { echo rust failed; exit 1; }; tail -n1 $L/rust4.log
bash ~/kit/debug.sh > $L/debug4.log 2>&1; tail -n1 $L/debug4.log; grep -q '^rc 0' $L/debug4.log || exit 1
bash ~/kit/suite.sh ~/r/tree-test/Devkit/desktop five 2 '^LoomDesktopTests\.(AnimationTests|RingTests|LayerStageTests|RowReplayTests|SpinnerTests)/'; date +%T
