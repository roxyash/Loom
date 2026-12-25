# libs.sh : package of main (marked), then only the marked Rust library of each other commit in the same tree; Swift files are the same in all of them
. ~/kit/env.sh; set -e; cd ~/r/tree-main; d=Devkit/gpui/src/desktop; mkdir -p $R/pkg
(cd Devkit/desktop && ./package.sh) > $R/log/package-main.log 2>&1
rm -rf $R/pkg/main; cp -a Devkit/desktop/dist/LoomDesktop $R/pkg/main; echo "main bed25979" > $R/pkg/main/commit; echo MAIN $(date +%T)
for p in "$@"; do bash ~/kit/lib.sh $p; done
