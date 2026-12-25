# final.sh : unmarked library of check-boxes-2, the suite with it, pictures of the calm commit
. ~/kit/env.sh; bash ~/kit/so.sh finalplain=a88fc05d+plain
LIB=$R/so/finalplain bash ~/kit/suite.sh $R/tree-test/Devkit/desktop final 2 > $R/log/suite-final.log 2>&1
cd ~/kit/tools; mkdir -p $R/log; mv $R/shots/media-grid-zoom $R/shots/first-media-grid-zoom
bash pair.sh media-grid-zoom - main fixed calm > $R/log/pair-calm-media-grid-zoom.log 2>&1 & (cd ~/kit/tools; mv $R/shots/media-grid-fling $R/shots/first-media-grid-fling; bash pair.sh media-grid-fling - main calm > $R/log/pair-calm-media-grid-fling.log 2>&1) & wait; echo FINAL $(date +%T)
