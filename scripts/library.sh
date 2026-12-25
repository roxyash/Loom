#!/bin/bash
# library.sh NAME [VARIABLE=VALUE...] : only the x86-64-v3 Rust library of the commit in $R/$TREE with other compiler settings, laid into a copy of the package BASE (Swift part and everything else stay the same files)
: "${R:=$HOME/r}"; export PATH=/opt/swift/usr/bin:$HOME/.cargo/bin:$PATH CARGO_PROFILE_RELEASE_LTO=thin; name=$1; shift
features=capture; pkg-config --atleast-version=1.0 libpipewire-0.3 && features+=,pipewire-camera
cd $R/${TREE:-tree2}/Devkit/gpui || exit 1; t=$R/lib-${DIR:-$name}; began=$(date +%s)
env RUSTFLAGS="-C target-cpu=x86-64-v3 ${FLAGS:-}" "$@" cargo ${CONFIG:-} rustc --release --locked --lib --crate-type cdylib --features $features --target x86_64-unknown-linux-gnu --target-dir $t -- -C link-arg=-Wl,-soname,libloom_gpui.so ${LINK:-} > $R/log/lib-$name.log 2>&1 || { tail -n 5 $R/log/lib-$name.log; exit 1; }
so=$(find $t/x86_64-unknown-linux-gnu/release -maxdepth 1 -name 'libloom_gpui*.so' | head -n 1)
rm -rf $R/pkg/$BASE-$name; cp -a $R/pkg/$BASE $R/pkg/$BASE-$name; cp $so $R/pkg/$BASE-$name/glibc-hwcaps/x86-64-v3/libloom_gpui.so; size $so; echo "$BASE-$name built in $(($(date +%s) - began)) s"
