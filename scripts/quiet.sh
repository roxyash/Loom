. ~/kit/env.sh
while pgrep -f tools/pair.sh > /dev/null; do sleep 1; done
JOBS=3 bash ~/kit/tools/count.sh main:media-grid-zoom:QUIET=1 again:media-grid-zoom:QUIET=1 newmain:media-grid-zoom:QUIET=1 base2:media-grid-zoom:QUIET=1 main:media-grid-zoom:QUIET=2 again:media-grid-zoom:QUIET=2 > $R/log/count-q1.txt 2>&1; date; grep -v "^    [a-z]" $R/log/count-q1.txt
JOBS=3 bash ~/kit/tools/count.sh main:media-grid-fling:QUIET=1 again:media-grid-fling:QUIET=1 newmain:media-grid-fling:QUIET=1 base2:media-grid-fling:QUIET=1 main:media-grid-fling:QUIET=2 again:media-grid-fling:QUIET=2 > $R/log/count-q2.txt 2>&1; date; grep -v "^    [a-z]" $R/log/count-q2.txt
JOBS=3 bash ~/kit/tools/count.sh newmain:media-grid-zoom:QUIET=2 base2:media-grid-zoom:QUIET=2 newmain:media-grid-fling:QUIET=2 base2:media-grid-fling:QUIET=2  > $R/log/count-q3.txt 2>&1; date; grep -v "^    [a-z]" $R/log/count-q3.txt
