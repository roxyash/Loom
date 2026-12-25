# hostlib.sh TREE NAME : release host library of the tree for the debug build of the tests, into $R/lib-NAME (target folder shared)
. ~/kit/env.sh; cd $R/$1/Devkit/gpui; export CARGO_TARGET_DIR=$R/target-host CARGO_PROFILE_RELEASE_LTO=thin; mkdir -p $R/lib-$2
cargo rustc --release --locked --lib --crate-type cdylib --features capture -- -C link-arg=-Wl,-soname,libloom_gpui.so && cp $CARGO_TARGET_DIR/release/libloom_gpui.so $R/lib-$2/; echo rc $? $(date +%T)
