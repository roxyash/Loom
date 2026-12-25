. ~/kit/env.sh; cd ~
for s in media-grid-zoom media-grid-fling chat-fling-live sticker-grid-fling search-typing chat-glass-chrome nested-cards; do bash ~/kit/tools/pair.sh $s - base base+ send; done > ~/r/log/pictures.out 2>&1; echo PICTURES DONE >> ~/r/log/pictures.out
