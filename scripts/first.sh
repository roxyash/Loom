# first.sh : the first answer, media-grid-zoom of main against f0481c48, count and pictures
. ~/kit/env.sh; until [ -e $R/pkg/boxes/commit ]; do sleep 1; done; cd ~/kit/tools
JOBS=2 bash count.sh main:media-grid-zoom boxes:media-grid-zoom > $R/log/count-zoom.log 2>&1 &
bash pair.sh media-grid-zoom - main main+ boxes > $R/log/pair-zoom.log 2>&1 & wait; echo FIRST $(date +%T)
