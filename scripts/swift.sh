#!/bin/bash
# swift.sh NAME FLAG... : only the Swift program of the tree with more flags of swift build, own scratch folder, laid into a copy of the package BASE (the library stays the same file)
: "${R:=$HOME/r}"; export PATH=/opt/swift/usr/bin:$HOME/.cargo/bin:$PATH LOOM_HOST_LIBRARY=$(ls -d $R/tree/Devkit/gpui/target/release $R/tree/Devkit/gpui/target/desktop 2>/dev/null | head -1); [ -e $R/library ] && LOOM_HOST_LIBRARY=$(readlink -f $R/library)
name=$1; shift; args=(-c release --static-swift-stdlib -Xlinker --no-export-dynamic -Xswiftc -use-ld=lld -Xlinker -z -Xlinker nostart-stop-gc -Xlinker -z -Xlinker pack-relative-relocs --scratch-path ${SCRATCH:-$R/swift-$name} "$@")
cd $R/${TREE:-tree}/Devkit/desktop || exit 1; began=$(date +%s)
swift build "${args[@]}" > $R/log/swift-$name.log 2>&1 || { grep error -A5 $R/log/swift-$name.log | head -40; tail -n 5 $R/log/swift-$name.log; exit 1; }
bin=$(swift build "${args[@]}" --show-bin-path)
rm -rf $R/pkg/$BASE-$name; cp -a $R/pkg/$BASE $R/pkg/$BASE-$name; cp $bin/LoomDesktop $R/pkg/$BASE-$name/LoomDesktop; size $bin/LoomDesktop; echo "$BASE-$name built in $(($(date +%s) - began)) s"
