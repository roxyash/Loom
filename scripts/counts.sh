# counts.sh : main thread, after the pictures; six plays of the fling for main and search, three of the media scenes for the rest
. ~/kit/env.sh; cd ~/kit/tools; until grep -q PAIRS $R/log/pairs.log; do sleep 2; done
c() { n=$1; shift; JOBS=4 bash count.sh "$@" > $R/log/count-$n.log 2>&1; echo "$n $(date +%T)"; }
c typing main:search-typing search:search-typing all:search-typing main2:search-typing
c small main:chat-fling-live search:chat-fling-live all:chat-fling-live main2:chat-fling-live main:sticker-grid-fling search:sticker-grid-fling all:sticker-grid-fling main2:sticker-grid-fling
l=; for k in 1 2 3; do for p in main boxes search all; do l="$l $p:media-grid-zoom:P=$k $p:media-grid-fling:P=$k"; done; done; c media $l
l=; for k in 4 5 6; do for p in main search; do l="$l $p:media-grid-fling:P=$k"; done; done; c fling $l main:chat-stream-burst all:chat-stream-burst
JOBS=3 bash total.sh main:media-grid-zoom boxes:media-grid-zoom all:media-grid-zoom main:media-grid-fling boxes:media-grid-fling all:media-grid-fling > $R/log/total.log 2>&1; echo "TOTALS $(date +%T)"
