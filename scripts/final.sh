. ~/kit/env.sh
while pgrep -f "scripts/suite.sh|prepare.sh" > /dev/null; do sleep 2; done
for s in media-grid-zoom media-grid-fling; do ONE=1 bash ~/kit/tools/pair.sh $s - newmain base3 > $R/log/pair-$s-base3.txt 2>&1 & done; wait
grep -h -A1 against $R/log/pair-media-grid-*-base3.txt | cut -c1-460
a=(); for q in 1 2; do for s in media-grid-zoom media-grid-fling; do a+=(base3:$s:QUIET=$q); done; done
for s in search-typing sticker-grid-fling chat-fling-live chat-stream-burst; do a+=(newmain:$s:QUIET=1 base2:$s:QUIET=1 base3:$s:QUIET=1 newmain:$s:QUIET=2); done
JOBS=3 bash ~/kit/tools/count.sh "${a[@]}" > $R/log/count-q4.txt 2>&1; date; grep -c " rc 0" $R/log/count-q4.txt
