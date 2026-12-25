. ~/kit/env.sh; cd $R/tree-$1/Devkit/gpui
CARGO_PROFILE_RELEASE_LTO=thin cargo rustc --release --locked --lib --crate-type cdylib --features capture -- -C link-arg=-Wl,-soname,libloom_gpui.so > $R/log/rust-$1.log 2>&1; echo rc $? $(date +%T)
mkdir -p $R/lib-$1; cp target/release/libloom_gpui.so $R/lib-$1/; ls -la $R/lib-$1
