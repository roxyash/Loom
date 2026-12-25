# pairs.sh : pictures of the other scenes, two scenes at a time, then the processor renderer
. ~/kit/env.sh; cd ~/kit/tools
wg() { bash pair.sh $1 - main main+ boxes fixed > $R/log/pair-$1.log 2>&1; echo "$1 $(date +%T)"; }
cp_() { GPUI_RENDERER=cpu bash pair.sh $1 - main main+ boxes fixed > $R/log/pair-cpu-$1.log 2>&1; echo "cpu $1 $(date +%T)"; }
wg media-grid-fling & wg chat-fling-live & wait; wg sticker-grid-fling & wg search-typing & wait
wg chat-stream-burst & cp_ media-grid-zoom & wait; cp_ media-grid-fling; echo PAIRS
