#!/bin/bash
# again.sh NAME BASE : after a change of Rust alone: the x86-64-v3 library again in the build folder of build.sh ($R/$TREE), laid into a copy of the package BASE
: "${R:=$HOME/r}"; export PATH=/opt/swift/usr/bin:$HOME/.cargo/bin:$PATH CARGO_PROFILE_RELEASE_LTO=thin; cd $R/${TREE:-tree1}/Devkit/gpui || exit 1
features=capture; pkg-config --atleast-version=1.0 libpipewire-0.3 && features+=,pipewire-camera; t=$PWD/target/release/x86-64-v3
RUSTFLAGS=" -C target-cpu=x86-64-v3" cargo rustc --release --locked --lib --crate-type cdylib --features $features --message-format=json-render-diagnostics --target x86_64-unknown-linux-gnu --target-dir $t -- -C link-arg=-Wl,-soname,libloom_gpui.so 2> $R/log/again-$1.log | python3 ../desktop/package-library.py libloom_gpui.so > $R/log/again-$1.where || { grep -E '^error' -A9 $R/log/again-$1.log | head -80; exit 1; }
rm -rf $R/pkg/$1; cp -al $R/pkg/$2 $R/pkg/$1; f=$R/pkg/$1/glibc-hwcaps/x86-64-v3/libloom_gpui.so; rm $f; cp $(cat $R/log/again-$1.where)/libloom_gpui.so $f; echo "$1 $(git rev-parse HEAD)$(git diff --quiet || echo +)" > $R/pkg/$1/commit.new; mv $R/pkg/$1/commit.new $R/pkg/$1/commit; cat $R/pkg/$1/commit
