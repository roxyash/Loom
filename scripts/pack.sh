# pack.sh TREE NAME NOTE : package out of an incremental build of TREE
. ~/v/mine/env.sh; set -e; t=$R/tree-$1/Devkit; o=$R/pkg/$2; p=$t/desktop/.build/x86_64-unknown-linux-gnu/release; rm -rf $o; mkdir -p $o
cp $t/gpui/target/release/libloom_gpui.so $o/; cp -R $t/desktop/{demo,fixtures,README.md,zoneinfo} $o/; [ -d $t/desktop/assets ] && cp -R $t/desktop/assets $o/
for b in $p/Loom_*.bundle $p/Loom_*.resources; do [ -e "$b" ] && cp -R $b $o/; done; cp $p/LoomDesktop $o/; echo "$2 $(git -C $t rev-parse HEAD) $3" | tee $o/commit
