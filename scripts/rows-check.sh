# rows-check.sh : counts of both scenes, then the pictures of all 240 steps, main twice for the noise
. ~/kit/env.sh; JOBS=4 bash ~/kit/tools/count.sh main:media-grid-zoom rows:media-grid-zoom main:media-grid-fling rows:media-grid-fling > $R/log/count.out 2>&1; cat $R/log/count.out
for s in media-grid-zoom media-grid-fling; do bash ~/kit/tools/pair.sh $s - main main+ rows > $R/log/pair-$s.out 2>&1; cat $R/log/pair-$s.out; done; date +%T
