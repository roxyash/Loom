# rt.sh FILTER... : build the Rust test binary of tree-test and run the tests that match
. ~/kit/env.sh; cd ~/r/tree-test/Devkit/gpui; cargo test --locked --lib --features capture --no-run > ~/r/log/rt.log 2>&1 || { grep -E "^error" -A7 ~/r/log/rt.log | head -${N:-60}; exit 1; }
b=$(grep -oE 'target/debug/[^)]*' ~/r/log/rt.log | tail -1); $b "$@" 2>&1 | grep -E "^test |panicked|assert|left|right|error" | cut -c1-300
