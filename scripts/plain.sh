# plain.sh TREE : host library for the debug build, dependencies shared with the first plain build
. ~/kit/env.sh; cd $R/$1/Devkit/gpui; export CARGO_TARGET_DIR=$R/tree-test/Devkit/gpui/target; mkdir -p $R/lib-$1
cargo rustc --release --locked --lib --crate-type cdylib --features capture -- -C link-arg=-Wl,-soname,libloom_gpui.so && cp $CARGO_TARGET_DIR/release/libloom_gpui.so $R/lib-$1/; echo rc $? $(date +%T)
