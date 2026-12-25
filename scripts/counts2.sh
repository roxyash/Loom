#!/bin/bash
# counts2.sh PKG... : main thread of every step in all six scenes for each package, 4 at a time
for s in media-grid-zoom media-grid-fling search-typing chat-fling-live sticker-grid-fling chat-stream-burst; do for p in "$@"; do a="$a $p:$s"; done; done
JOBS=${JOBS:-4} bash ~/kit/tools/count.sh $a
