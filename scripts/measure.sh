# measure.sh : pictures, then counts of the three scenes, main against all2, nothing else running
. ~/kit/env.sh; cd ~/r; S="media-grid-zoom media-grid-fling search-typing"
for s in $S; do ONE=1 bash ~/kit/tools/pair.sh $s - main main+ all2 > log/pair-$s.txt 2>&1; echo "PAIR $s $(date +%T)"; tail -4 log/pair-$s.txt | cut -c1-300; done
