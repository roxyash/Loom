# pack.sh NAME LIBTREE SWIFTTREE : Swift part of SWIFTTREE built in tree-whole (or tree-main), library of LIBTREE, package to $R/pkg/NAME
. ~/kit/env.sh; set -e; n=$1 lib=$R/tree-$2/Devkit/gpui/target/release t=$R/tree-$3/Devkit/desktop; cd $t; o=$R/pkg/$n; p=$t/.build/x86_64-unknown-linux-gnu/release
rm -rf $o; mkdir -p $o; cp $lib/libloom_gpui.so $o/; cp -R demo fixtures README.md zoneinfo $o/; [ -d assets ] && cp -R assets $o/
for b in $p/Loom_*.bundle $p/Loom_*.resources; do [ -e "$b" ] && cp -R $b $o/; done; cp $p/LoomDesktop $o/; echo "$n $(git rev-parse HEAD) $4" | tee $o/commit
