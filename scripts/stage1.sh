# stage1.sh : package of boxes (program of main, library of the branch), first counts and pictures while the other programs compile
. ~/kit/env.sh; until grep -q "MAIN rc" $R/log/prep-main.log; do sleep 1; done
rm -rf $R/pkg/boxes; cp -a $R/pkg/main $R/pkg/boxes; cp $R/so/boxes/libloom_gpui.so $R/pkg/boxes/; echo "boxes $(git -C $R/tree-b rev-parse check-ready-boxes)" > $R/pkg/boxes/commit
ln -sfn $R/pkg/main $R/pkg/main2; cd ~/kit/tools
bash pair.sh media-grid-zoom - main main+ boxes > $R/log/pair-boxes-media-grid-zoom.log 2>&1 &
JOBS=2 bash count.sh main:media-grid-zoom boxes:media-grid-zoom main:search-typing main2:search-typing > $R/log/count-1.log 2>&1; wait; echo STAGE1 $(date +%T)
