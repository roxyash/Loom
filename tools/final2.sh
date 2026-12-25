export R=~/r; cd ~/kit/tools
while [ ! -s ~/r/pkg/fling11/commit ]; do sleep 1; done
while pgrep -f "go.sh fling11" > /dev/null; do sleep 1; done
JOBS=2 ./count.sh main:media-grid-fling fling11:media-grid-fling main:search-typing fling11:search-typing > ~/r/final2-count.log 2>&1
for s in media-grid-zoom chat-fling-live sticker-grid-fling emoji-picker-fling search-typing media-grid-fling; do ./pair.sh $s - main fling11 > ~/r/final2-pair-$s.log 2>&1; done
JOBS=2 ./count.sh main:media-grid-zoom fling11:media-grid-zoom main:chat-fling-live fling11:chat-fling-live main:sticker-grid-fling fling11:sticker-grid-fling main:emoji-picker-fling fling11:emoji-picker-fling > ~/r/final2-count-others.log 2>&1
