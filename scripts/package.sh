# package.sh NAME : marked Release package of the tree tree-NAME, no picture tool
. ~/kit/env.sh; cd $R/tree-$1; (cd Devkit/desktop && ./package.sh) > $R/log/package-$1.log 2>&1 || { echo FAILED; grep -E error -A6 $R/log/package-$1.log | head -40; exit 1; }
rm -rf $R/pkg/$1; cp -a Devkit/desktop/dist/LoomDesktop $R/pkg/$1; echo "$1 $(git rev-parse HEAD)" > $R/pkg/$1/commit; echo "$1 mark $(nm $R/pkg/$1/libloom_gpui.so | grep -c loom_flight_mark) $(date +%T)"
