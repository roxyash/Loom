# packages.sh NAME=COMMIT... : one tree, one host library (marked), Swift part per commit
. ~/kit/env.sh; set -e; mkdir -p $R/pkg; cd $R/tree-pkg
for p in "$@"; do n=${p%%=*}; c=$(git rev-parse "${p#*=}^{commit}"); began=$(date +%s)
 git checkout -q --detach $c
 [ -z "$(git diff --name-only ce0d1e34 $c -- Devkit/gpui)" ] || { echo gpui differs; exit 1; }
 (cd Devkit/desktop && ./package.sh) > $R/log/package-$n.log 2>&1 || { grep -E 'error' -A6 $R/log/package-$n.log | head -60; exit 1; }
 rm -rf $R/pkg/$n; cp -a Devkit/desktop/dist/LoomDesktop $R/pkg/$n; echo "$n $c" > $R/pkg/$n/commit
 echo "$n $c $(( $(date +%s)-began )) s mark $(nm $R/pkg/$n/libloom_gpui.so | grep -c loom_flight_mark) $(sha256sum $R/pkg/$n/LoomDesktop $R/pkg/$n/libloom_gpui.so | cut -c1-12 | xargs)"
done
