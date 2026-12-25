#!/bin/bash
# profile.sh rust|swift : waits for the instrumented build, plays the six scenes, merges two profiles (all = six scenes, other = the three that the clock does not measure), builds both
export R=$HOME/r BASE=main PATH=/opt/swift/usr/bin:$HOME/.cargo/bin:$PATH; cd ~/v; kind=$1; say() { echo "$(date -u +%H:%M:%S) $*"; }
other="chat-fling-live sticker-grid-fling chat-stream-burst"; clocked="media-grid-fling media-grid-zoom search-typing"; p=$R/profile-$kind; mkdir -p $p
if [ $kind = rust ]; then
  until grep -q "lib-gen rc" $R/log/after.out; do sleep 3; done; grep -q "rc 0" $R/log/after.out || { say library failed; exit 1; }
  until [ -e $R/pkg/main/commit ]; do sleep 3; done; pkg=main-libgen; rm -rf $R/pkg/$pkg; cp -a $R/pkg/main $R/pkg/$pkg
  cp $R/lib-gen/x86_64-unknown-linux-gnu/release/libloom_gpui.so $R/pkg/$pkg/glibc-hwcaps/x86-64-v3/; tool=$(cd $R/tree2/Devkit/gpui && rustc --print sysroot)/lib/rustlib/x86_64-unknown-linux-gnu/bin/llvm-profdata
else
  until grep -q "built in\|rror" $R/log/swift-gen.out; do sleep 3; done; until [ -e $R/pkg/main/commit ]; do sleep 3; done; pkg=main-gen; tool=/opt/swift/usr/bin/llvm-profdata
  bin=$(find $R/swift-gen/ -path '*release/LoomDesktop' -type f | head -1); rm -rf $R/pkg/$pkg; cp -a $R/pkg/main $R/pkg/$pkg; cp $bin $R/pkg/$pkg/LoomDesktop
fi
[ -n "${TRAINED:-}" ] || flock $R/train.lock scripts/train.sh $pkg $p $other $clocked
files() { for s in "$@"; do if [ $kind$s = swiftchat-fling-live ]; then echo $p/$s.one; else ls $p/$s-*.profraw; fi; done; }
[ $kind = swift ] && python3 -I scripts/plusone.py $p/chat-fling-live-*.profraw $p/chat-fling-live.one
$tool merge -o $p/all.profdata $(files $other $clocked); $tool merge -o $p/other.profdata $(files $other); $tool show $p/all.profdata; $tool show $p/other.profdata; ls -l $p/*.profdata
for set in all other; do say build $kind $set
  if [ $kind = rust ]; then FLAGS="-Cprofile-use=$p/$set.profdata" scripts/library.sh use-$set
  else scripts/swift.sh use-$set -Xswiftc -profile-use=$p/$set.profdata; fi
done; say done
