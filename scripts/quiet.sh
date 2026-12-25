# quiet.sh : after everything else: pictures without load, then repeats of a03b77df and f0481c48
. ~/kit/env.sh; cd ~/kit/tools; until grep -q COUNTS $R/log/counts-out.log && grep -q MORE $R/log/more.log; do sleep 2; done
bash pair.sh media-grid-zoom - main main+ fixed boxes > $R/log/pair-quiet-zoom.log 2>&1; echo QUIETPAIR
l=; for k in x y; do for p in main a03 boxes; do ln -sfn $(readlink -f $R/pkg/$p) $R/pkg/$p$k; l="$l $p$k:media-grid-fling $p$k:media-grid-zoom"; done; done
JOBS=4 bash count.sh $l > $R/log/count-quiet.log 2>&1; echo QUIETALL $(date +%T)
