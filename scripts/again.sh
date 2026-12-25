# again.sh : search-typing of main twice more, beside the totals; the first two plays lost their parts to a collector of a stopped count
. ~/kit/env.sh; cd ~/kit/tools; until grep -q "^fling" $R/log/counts.log; do sleep 2; done
JOBS=1 bash count.sh main:search-typing main2:search-typing > $R/log/count-typing-main.log 2>&1; echo "AGAIN $(date +%T)"
