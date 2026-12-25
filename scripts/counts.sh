. ~/kit/env.sh; cd ~; a=()
for s in media-grid-zoom media-grid-fling chat-fling-live sticker-grid-fling search-typing chat-glass-chrome nested-cards; do a+=(base:$s base:$s:AGAIN=1 send:$s); done
JOBS=4 bash ~/kit/tools/count.sh "${a[@]}" > ~/r/log/count.out 2>&1; echo COUNT DONE >> ~/r/log/count.out
