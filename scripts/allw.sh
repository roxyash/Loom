#!/bin/bash
# allw.sh : the package allw = the Rust libraries of tree-all (ce84d264, byte for byte the ones of `all`) and the Swift program of tree-allw, laid out as package.sh does
R=~/r; a=$R/tree-all/Devkit/gpui/target/release; o=$R/pkg/allw; rm -rf $o; mkdir -p $o/glibc-hwcaps/x86-64-v3; cd $R/tree-allw/Devkit/desktop
cp $a/libloom_gpui.so $o/; cp $a/x86-64-v3/x86_64-unknown-linux-gnu/release/libloom_gpui.so $o/glibc-hwcaps/x86-64-v3/
p=$(ls -d .build/x86_64-unknown-linux-gnu/release); cp -R demo fixtures README.md zoneinfo $o/; for b in $p/Loom_*.bundle $p/Loom_*.resources; do [ -e $b ] && cp -R $b $o/; done; [ -d assets ] && cp -R assets $o/; cp $p/LoomDesktop $o/
echo "allw ce84d264+worker.patch" | tee $o/commit
