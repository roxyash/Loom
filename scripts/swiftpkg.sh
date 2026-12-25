# swiftpkg.sh NAME=COMMIT[=LIB] ... : after the package of main, in tree-main: only Devkit/desktop of COMMIT, incremental; LIB = library of $R/so to put beside it (default: that of main)
. ~/kit/env.sh; until grep -q "MAIN rc" $R/log/prep-main.log; do sleep 2; done; set -e; cd $R/tree-main
for p in "$@"; do IFS== read -r n c l <<< "$p"; git diff --quiet 5985f907 $c -- . ':!Devkit/gpui' ':!Devkit/desktop' || { echo "$n: more than Devkit differs"; exit 1; }
git checkout -q $c -- Devkit/desktop; (cd Devkit/desktop && nice -n 10 ./package.sh) > $R/log/package-$n.log 2>&1 || { grep " error:" $R/log/package-$n.log | sort -u | head; exit 1; }
rm -rf $R/pkg/$n; cp -a Devkit/desktop/dist/LoomDesktop $R/pkg/$n; [ -z "$l" ] || cp $R/so/$l/libloom_gpui.so $R/pkg/$n/
echo "$n $(git rev-parse $c) lib ${l:-main}" | tee $R/pkg/$n/commit; echo "$n program $(sha256sum $R/pkg/$n/LoomDesktop | cut -c1-12) lib $(sha256sum $R/pkg/$n/libloom_gpui.so | cut -c1-12) $(date +%T)"; done; echo SWIFTALL
