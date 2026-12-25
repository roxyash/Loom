# more.sh : after the pictures: all threads together with the software rasterizer drawing, then the calm commit
. ~/kit/env.sh; cd ~/kit/tools; until grep -q PAIRS $R/log/pairs.log; do sleep 1; done
for p in main main2 boxes; do ln -sfn $(readlink -f $R/pkg/$p) $R/pkg/rast-$p; done
JOBS=2 bash count.sh fixed:media-grid-fling calm:media-grid-zoom calm:media-grid-fling > $R/log/count-calm.log 2>&1 &
RAST=1 JOBS=2 bash count.sh rast-main:media-grid-zoom rast-boxes:media-grid-zoom rast-main:media-grid-fling rast-boxes:media-grid-fling rast-main2:media-grid-zoom > $R/log/count-rast.log 2>&1 & wait; echo MORE $(date +%T)
