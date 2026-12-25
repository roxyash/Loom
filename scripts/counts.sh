# counts.sh : main thread, all scenes, after first.sh
. ~/kit/env.sh; cd ~/kit/tools; until grep -q FIRST $R/log/first.log; do sleep 1; done
l="main2:media-grid-zoom a03:media-grid-zoom fixed:media-grid-zoom"
for s in media-grid-fling search-typing chat-stream-burst sticker-grid-fling chat-fling-live; do for p in main main2 a03 boxes; do l="$l $p:$s"; done; done
JOBS=${1:-2} bash count.sh $l > $R/log/counts.log 2>&1; echo COUNTS $(date +%T)
