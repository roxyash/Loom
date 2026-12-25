export R=~/r; cd ~/kit/tools
JOBS=2 ./count.sh main:media-grid-fling fling9:media-grid-fling main:media-grid-zoom fling9:media-grid-zoom main:chat-fling-live fling9:chat-fling-live main:sticker-grid-fling fling9:sticker-grid-fling main:search-typing fling9:search-typing main:emoji-picker-fling fling9:emoji-picker-fling > ~/r/final-count.log 2>&1
for s in media-grid-zoom chat-fling-live sticker-grid-fling emoji-picker-fling search-typing; do ./pair.sh $s - main fling9 > ~/r/final-pair-$s.log 2>&1; done
