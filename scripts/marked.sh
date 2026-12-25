# marked.sh TREE... : marked host libraries with thin LTO like package.sh, one shared target folder, so only the last crate is built per tree
. ~/kit/env.sh; set -e; export CARGO_TARGET_DIR=$R/target-lto CARGO_PROFILE_RELEASE_LTO=thin
for t in "$@"; do cd $R/tree-$t/Devkit/gpui; cargo rustc --release --locked --lib --crate-type cdylib --features capture -- -C link-arg=-Wl,-soname,libloom_gpui.so
mkdir -p $R/lib-$t; cp $R/target-lto/release/libloom_gpui.so $R/lib-$t/; echo "$t mark $(nm $R/lib-$t/libloom_gpui.so | grep -c loom_flight_mark) sum $(sha256sum < $R/lib-$t/libloom_gpui.so | cut -c1-12) $(date +%T)"; done; echo rc 0
