. ~/kit/env.sh; set -e; cd $R/tree-test/Devkit/gpui; export CARGO_TARGET_DIR=$R/rust-target
cargo rustc --release --locked --lib --crate-type cdylib --features capture -- -C link-arg=-Wl,-soname,libloom_gpui.so
rm -f $R/lib-plain/libloom_gpui.so; cp $CARGO_TARGET_DIR/release/libloom_gpui.so $R/lib-plain/; echo PLAIN $(date +%T)
