. ~/kit/env.sh; cd ~; until grep -q "PICTURES DONE" ~/r/log/pictures.out; do sleep 2; done
for s in media-grid-zoom chat-fling-live; do CORES=0-3 bash ~/kit/tools/times.sh $s 5 base send base+; done > ~/r/log/memory.out 2>&1; echo MEMORY DONE >> ~/r/log/memory.out
s=media-grid-fling; JOBS=2 bash ~/kit/tools/count.sh base:$s:LOAD=1 send:$s:LOAD=1 base:$s:LOAD=2 send:$s:LOAD=2 base:$s:LOAD=3 send:$s:LOAD=3 > ~/r/log/load.out 2>&1; echo LOAD DONE >> ~/r/log/load.out
