# pictures.sh : off, off again and on, four scenes, X11 and then Wayland at three scales; the three runs of a scene go side by side
on=LOOM_APART=1:LOOM_APART_WAIT=1:LOOM_APART_STATS=1
for s in ${X:-media-grid-zoom media-grid-fling search-typing chat-fling-live}; do bash ~/kit/tools/window.sh $s sys sys+ sys:$on; done
for s in media-grid-zoom media-grid-fling search-typing chat-fling-live; do bash ~/kit/wayland.sh $s 1 sys sys+ sys:$on; done
for k in 1.25 2; do bash ~/kit/wayland.sh chat-fling-live $k sys sys+ sys:$on; done
echo DONE
