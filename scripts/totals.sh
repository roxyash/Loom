# totals.sh : step 5, all threads together
. ~/kit/env.sh; cd ~/kit/tools; until grep -q QUIETALL $R/log/quiet.log; do sleep 2; done
JOBS=3 bash total.sh main:media-grid-zoom main2:media-grid-zoom boxes:media-grid-zoom main:media-grid-fling main2:media-grid-fling boxes:media-grid-fling > $R/log/total.log 2>&1; echo TOTALS $(date +%T)
