# after.sh : after the totals and the new programs: memory alone on the machine, then pictures and counts of search2, all2 and the sweep
. ~/kit/env.sh; cd ~/kit/tools; until grep -q TOTALS $R/log/counts.log && grep -q BUNDLES $R/log/fix.log; do sleep 2; done
rm -rf $R/pkg/sweep; cp -a $R/pkg/main $R/pkg/sweep; cp $R/so/sweep/libloom_gpui.so $R/pkg/sweep/; echo "sweep $(cut -d' ' -f2 $R/so/sweep/commit) program of main" > $R/pkg/sweep/commit
for s in media-grid-zoom media-grid-fling; do python3 ~/kit/memory.py 5 $s main boxes all2; done > $R/log/memory.log 2>&1; echo "MEMORY $(date +%T)"
w() { bash pair.sh $1 - main main+ search2 all2 $2 > $R/log/pair2-$1.log 2>&1; echo "$1 $(date +%T)"; }
w media-grid-zoom sweep; w media-grid-fling sweep; w chat-fling-live & w sticker-grid-fling & wait; w search-typing & w chat-stream-burst & wait; echo "PAIRS2 $(date +%T)"
l=; for k in 1 2 3; do l="$l search2:media-grid-fling:P=$k all2:media-grid-fling:P=$k sweep:media-grid-fling:P=$k"; done; for k in 4 5 6; do l="$l search2:media-grid-fling:P=$k"; done
JOBS=4 bash count.sh $l > $R/log/count2-fling.log 2>&1; echo "FLING2 $(date +%T)"
l=; for k in 1 2; do l="$l search2:media-grid-zoom:P=$k all2:media-grid-zoom:P=$k sweep:media-grid-zoom:P=$k"; done
JOBS=4 bash count.sh $l search2:search-typing all2:search-typing > $R/log/count2-zoom.log 2>&1; echo "ZOOM2 $(date +%T)"
JOBS=4 bash count.sh search2:chat-fling-live all2:chat-fling-live sweep:chat-fling-live search2:sticker-grid-fling all2:sticker-grid-fling sweep:sticker-grid-fling all2:chat-stream-burst > $R/log/count2-small.log 2>&1; echo "SMALL2 $(date +%T)"
