# setup.sh : the four packages; main and search with the library so/maincheck, boxes and all with so/boxes, both built in tree-b with thin LTO
. ~/kit/env.sh; cd $R/pkg; cp $R/so/maincheck/libloom_gpui.so main/; cp $R/so/maincheck/libloom_gpui.so search/
rm -rf boxes; cp -a main boxes; cp $R/so/boxes/libloom_gpui.so boxes/; echo "boxes $(git -C $R/tree-b rev-parse check-ready-boxes) program of main" > boxes/commit
ln -sfn $R/pkg/main main2; for p in main boxes search all; do echo "$(cat $p/commit) | program $(sha256sum $p/LoomDesktop | cut -c1-12) library $(sha256sum $p/libloom_gpui.so | cut -c1-12)"; done
