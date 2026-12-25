#!/bin/bash
# fast.sh NAME [TREE] : library of the tree as it stands (marked if the marks are in it) with the finished target folder of tree-mix, then the package NAME = mix with that library
. ~/kit/env.sh; t=${2:-tree-b}; d=$R/$t/Devkit/gpui/src/desktop; cd $R/$t; s=$(date +%s)
if ! grep -q loom_flight_mark $d/window.rs; then python3 -I ~/kit/tools/mark.py $d/window.rs; python3 -I ~/kit/tools/shots.py $d/window.rs $d/mod.rs; cp ~/kit/tools/shots.rs $d/shots.rs; fi
export CARGO_TARGET_DIR=$R/target-$t CARGO_PROFILE_RELEASE_LTO=thin; [ -d $CARGO_TARGET_DIR ] || cp -a $R/tree-mix/Devkit/gpui/target $CARGO_TARGET_DIR
(cd Devkit/gpui && cargo rustc --release --locked --lib --crate-type cdylib --features capture -- -C link-arg=-Wl,-soname,libloom_gpui.so) > $R/log/fast-$1.log 2>&1 || { grep -E "^error" -A9 $R/log/fast-$1.log | head -60; exit 1; }
mkdir -p $R/so/$1; cp $CARGO_TARGET_DIR/release/libloom_gpui.so $R/so/$1/; echo "$1 $(git rev-parse HEAD) $(git diff --shortstat)" > $R/so/$1/commit
until [ -e $R/pkg/mix/commit ]; do sleep 1; done
rm -rf $R/pkg/$1; cp -a $R/pkg/mix $R/pkg/$1; cp $R/so/$1/* $R/pkg/$1/; echo "$1 built, $(( $(date +%s)-s )) s"
