. ~/kit/env.sh; cd ~/r/tree-probe/Devkit/gpui; export CARGO_TARGET_DIR=~/r/gpui-trace/target CARGO_PROFILE_RELEASE_LTO=off CARGO_PROFILE_RELEASE_OPT_LEVEL=1 CARGO_INCREMENTAL=1; s=$SECONDS
cargo rustc --release --locked --lib --crate-type cdylib --features capture -- -C link-arg=-Wl,-soname,libloom_gpui.so > ~/r/log/lib-trace.log 2>&1; echo "trace rc $? $((SECONDS-s)) s"
