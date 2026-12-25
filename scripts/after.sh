# after.sh : after the totals: memory alone on the machine, then pictures and counts of the sweep
. ~/kit/env.sh; cd ~/kit/tools; until grep -q TOTALS $R/log/counts.log; do sleep 2; done
rm -rf $R/pkg/sweep; cp -a $R/pkg/main $R/pkg/sweep; cp $R/so/sweep/libloom_gpui.so $R/pkg/sweep/; echo "sweep $(cat $R/so/sweep/commit | cut -d' ' -f2) program of main" > $R/pkg/sweep/commit
for s in media-grid-zoom media-grid-fling; do python3 ~/kit/memory.py 5 $s main boxes all; done > $R/log/memory.log 2>&1; echo "MEMORY $(date +%T)"
for s in media-grid-zoom media-grid-fling; do bash pair.sh $s - main main+ sweep > $R/log/pair-sweep-$s.log 2>&1; done; echo "SWEEPPAIRS $(date +%T)"
l=; for k in 1 2 3; do l="$l sweep:media-grid-zoom:P=$k sweep:media-grid-fling:P=$k"; done; JOBS=4 bash count.sh $l sweep:chat-fling-live sweep:sticker-grid-fling > $R/log/count-sweep.log 2>&1; echo "SWEEPCOUNTS $(date +%T)"
