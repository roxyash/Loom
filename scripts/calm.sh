# calm.sh : repeats for step 7, bab29742 against a88fc05d
. ~/kit/env.sh; cd ~/kit/tools; until grep -q TOTALS $R/log/totals-out.log; do sleep 2; done
l=; for k in x y; do for p in fixed calm; do ln -sfn $R/pkg/$p $R/pkg/$p$k; l="$l $p$k:media-grid-zoom $p$k:media-grid-fling"; done; done
JOBS=4 bash count.sh $l > $R/log/count-calm2.log 2>&1; echo CALM2 $(date +%T)
