#!/usr/bin/env bash
set -euo pipefail
name=libloom_gpui.so
out=$(realpath -m "$1")
export RUSTFLAGS="${2:-}" CARGO_PROFILE_RELEASE_LTO=thin CARGO_BUILD_TARGET=x86_64-unknown-linux-gnu
root=$PWD
cd Devkit/gpui
began=$(date +%s)
library=$(cargo rustc --release --locked --lib --crate-type cdylib --features capture --message-format=json-render-diagnostics -- -C "link-arg=-Wl,-soname,$name" | python3 "$root/Devkit/desktop/package-library.py" "$name")
echo "library built in $(($(date +%s) - began)) s with RUSTFLAGS=$RUSTFLAGS"
mkdir -p "$out"
cp "$library/$name" "$out/"
ls -l "$out"
