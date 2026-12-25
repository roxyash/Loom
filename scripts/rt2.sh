#!/bin/bash
# rt2.sh TREE FILTER... : debug build of the Rust test binary of TREE, then the tests that match, on the processor renderer
. ~/kit/env.sh; cd ~/r/$1/Devkit/gpui; shift; export CARGO_TARGET_DIR=$HOME/r/target-test
nice cargo test --locked --lib --features capture --no-run > ~/r/log/rt2.log 2>&1 || { grep -E "^error" -A9 ~/r/log/rt2.log | head -${N:-60}; exit 1; }
b=$(grep -oE '/[^ ()]*loom_gpui-[0-9a-f]*' ~/r/log/rt2.log | tail -1); echo $b > ~/r/testbin; $b "$@" 2>&1 | grep -E "^test |panicked|assert|left|right|error" | cut -c1-300
