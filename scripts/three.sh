. ~/kit/env.sh; cd ~; until grep -q "LIB3 rc" ~/r/log/lib3.out; do sleep 2; done; grep -q "LIB3 rc 0" ~/r/log/lib3.out || { echo THREE DONE failed > ~/r/log/three.out; exit 1; }
a=(); for i in 1 2 3; do for s in media-grid-zoom chat-fling-live sticker-grid-fling; do a+=(base:$s:THREE=$i send3:$s:THREE=$i); done; done
JOBS=2 bash ~/kit/tools/count.sh "${a[@]}" > ~/r/log/count3.out 2>&1; echo COUNT3 DONE >> ~/r/log/count3.out
mv ~/r/times ~/r/times-first
for s in media-grid-zoom chat-fling-live sticker-grid-fling; do CORES=0-3 bash ~/kit/tools/times.sh $s 5 base send3 base+; done > ~/r/log/memory3.out 2>&1
mv ~/r/shots ~/r/shots-first
for s in media-grid-zoom media-grid-fling chat-fling-live sticker-grid-fling search-typing chat-glass-chrome nested-cards; do bash ~/kit/tools/pair.sh $s - base base+ send3; done > ~/r/log/pictures3.out 2>&1
echo THREE DONE > ~/r/log/three.out
