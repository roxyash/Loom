# alltimes.sh : all five scenes, with drawing and without, program on cores 2,3, everything else on 0,1
. ~/kit/env.sh; export CORES=2,3; A=LOOM_APART_TIMES=1; O=thread:LOOM_APART=1:GPUI_RENDERER=cpu
for rast in 1 0; do for s in ${SCENES:-chat-fling-live media-grid-zoom media-grid-fling search-typing sticker-grid-fling}; do
echo "$(date +%T) rast $rast $s load $(cut -d' ' -f1-3 /proc/loadavg)"; RAST=$rast taskset -c 0,1 bash ~/kit/tools/times.sh $s ${ROUNDS:-5} thread:$A $O:$A $O:LOOM_APART_TICK=0:$A thread+:$A; done; done; echo ALLDONE
