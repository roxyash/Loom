# release.sh TREE NAME : Release program of the present state of TREE with the marked host library, into $R/pkg/NAME
. ~/kit/env.sh; set -eo pipefail; cd $R/tree-$1/Devkit/desktop; export LOOM_HOST_LIBRARY=$R/lib-$1; f="--static-swift-stdlib -Xlinker --no-export-dynamic -Xswiftc -use-ld=lld -Xlinker -z -Xlinker nostart-stop-gc -Xlinker -z -Xlinker pack-relative-relocs"
swift build -c release --product LoomDesktop $f; b=$(swift build -c release --show-bin-path $f); o=$R/pkg/$2; rm -rf $o; mkdir -p $o
cp $R/lib-$1/libloom_gpui.so $b/LoomDesktop $o/; cp -R demo fixtures zoneinfo $o/; for x in $b/Loom_*.resources $b/Loom_*.bundle; do [ -e $x ] && cp -R $x $o/; done
echo "$2 $(git rev-parse HEAD)" | tee $o/commit; echo rc 0 $(date +%T)
