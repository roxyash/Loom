while [ ! -s ~/r/pkg/flag/commit ]; do sleep 2; done; cd ~/verify; export KEEP=$(seq -s, 0 10 230)
JOBS=3 ~/kit/tools/count.sh flag:search-typing flag:chat-fling-live flag:sticker-grid-fling flag:media-grid-zoom flag:media-grid-fling > count-7.log 2>&1
grep -v ppp count-7.log; for s in search-typing chat-fling-live sticker-grid-fling; do ~/kit/tools/pair.sh $s - main main+ flag > pair-flag-$s.log 2>&1; echo "$s"; grep "equal in" pair-flag-$s.log; done
