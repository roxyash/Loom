. ~/kit/env.sh; export CORES=2,3; A=LOOM_APART_TIMES=1; O=thread:LOOM_APART=1:GPUI_RENDERER=cpu
for s in chat-fling-live media-grid-zoom media-grid-fling search-typing sticker-grid-fling; do echo "$(date +%T) $s"; taskset -c 0,1 bash ~/kit/tools/times.sh $s 5 $O:LOOM_APART_TICK=0:$A thread:$A $O:$A; done; echo ALLDONE
