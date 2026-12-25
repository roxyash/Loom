. ~/kit/env.sh; set -e; cd $R/tree-$1/Devkit/gpui
CARGO_PROFILE_RELEASE_LTO=thin cargo rustc --release --locked --lib --crate-type cdylib --features capture -- -C link-arg=-Wl,-soname,libloom_gpui.so
mkdir -p $R/lib-plain; cp target/release/libloom_gpui.so $R/lib-plain/; echo PLAIN $(date +%T)
