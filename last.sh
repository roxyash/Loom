cd ~/verify; while [ ! -s ~/r/pkg/probe/commit ]; do sleep 3; done
export KEEP=$(seq -s, 0 10 230); JOBS=1 ~/kit/tools/count.sh probe:search-typing > count-probe.log 2>&1; grep -v ppp count-probe.log
python3 -I ~/verify/letters.py ~/kit/tools ~/r/cg/probe-search-typing
while [ ! -s ~/r/pkg/final/commit ]; do sleep 3; done; sleep 5; uptime
python3 -I times.py search-typing 10 0-3 main flag main+; uptime
sed 's/main: /main: /' /dev/null
mkdir -p ~/r/cg2; for s in media-grid-fling media-grid-zoom; do for p in main flag; do cp -r ~/r/cg/$p-$s ~/r/cg2/; done; done
JOBS=4 ~/kit/tools/count.sh main:media-grid-fling:P=2 flag:media-grid-fling:P=2 main:media-grid-fling:P=3 flag:media-grid-fling:P=3 > count-fling.log 2>&1; grep -v ppp count-fling.log
JOBS=3 ~/kit/tools/count.sh final:search-typing final:chat-fling-live > count-final.log 2>&1; grep -v ppp count-final.log
