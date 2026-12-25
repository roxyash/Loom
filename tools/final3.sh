export R=~/r; cd ~/kit/tools
while pgrep -f final2.sh > /dev/null; do sleep 1; done
./pair.sh chat-stream-burst - main main+ fling11 > ~/r/final3-pair-burst.log 2>&1
./pair.sh media-grid-fling - main:GPUI_RENDERER=cpu fling11:GPUI_RENDERER=cpu > ~/r/final3-pair-cpu.log 2>&1
JOBS=2 ./count.sh main:chat-stream-burst fling11:chat-stream-burst > ~/r/final3-count-burst.log 2>&1
