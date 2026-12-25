#!/bin/bash
# both.sh NAME : library and Swift program of $R/tree-NAME at the same time (package.sh does one after the other), then package.sh, which finds both finished
. ~/kit/env.sh; cd $R/tree-$1; export CARGO_PROFILE_RELEASE_LTO=thin; s=$(date +%s)
(cd Devkit/gpui && cargo rustc --release --locked --lib --crate-type cdylib --features capture -- -C link-arg=-Wl,-soname,libloom_gpui.so > $R/log/cargo-$1.log 2>&1; echo "cargo rc $? $(( $(date +%s)-s )) s" | tee -a $R/log/both-$1.log) &
(cd Devkit/desktop && LOOM_HOST_LIBRARY=$R/tree-$1/Devkit/gpui/target/release swift build -c release --static-swift-stdlib -Xlinker --no-export-dynamic > $R/log/swift-$1.log 2>&1; echo "swift rc $? $(( $(date +%s)-s )) s" | tee -a $R/log/both-$1.log) & wait
(cd Devkit/desktop && ./package.sh) > $R/log/package-$1.log 2>&1 || { tail -20 $R/log/package-$1.log; exit 1; }
rm -rf $R/pkg/$1; mkdir -p $R/pkg; cp -a Devkit/desktop/dist/LoomDesktop $R/pkg/$1; echo "$1 $(git rev-parse HEAD)" | tee $R/pkg/$1/commit; echo "mark $(nm $R/pkg/$1/libloom_gpui.so | grep -c loom_flight_mark) $(( $(date +%s)-s )) s"
