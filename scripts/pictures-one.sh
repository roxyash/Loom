# pictures-one.sh : check-system-2, off, off again and on, five scenes on X11, active fixed on all sides
for s in media-grid-zoom media-grid-fling search-typing chat-fling-live sticker-grid-fling; do bash ~/kit/tools/window-active.sh $s one one+ one:LOOM_APART=1:LOOM_APART_WAIT=1:LOOM_APART_STATS=1; done; echo DONE
