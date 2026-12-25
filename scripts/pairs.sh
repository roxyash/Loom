# pairs.sh : pictures of all six scenes and of the zoom at a scale of 1.25
. ~/kit/env.sh; cd ~/kit/tools; w() { bash pair.sh $1 - main main+ boxes search all > $R/log/pair-$1.log 2>&1; echo "$1 $(date +%T)"; }
w media-grid-zoom; w media-grid-fling; S=GPUI_X11_SCALE_FACTOR=1.25; bash pair.sh media-grid-zoom - main:$S main+:$S boxes:$S all:$S > $R/log/pair-zoom-125.log 2>&1; echo "zoom at 1.25 $(date +%T)"
w chat-fling-live & w sticker-grid-fling & wait; w search-typing & w chat-stream-burst & wait; echo PAIRS
