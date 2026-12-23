#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/../.."
flags=(-c release --static-swift-stdlib)
swift build "${flags[@]}" --product loomc
swift build "${flags[@]}" --product twins
products=$(swift build "${flags[@]}" --show-bin-path)
out=Devkit/desktop/dist/LoomDesktop
mkdir -p "$out"
cp "$products/loomc" "$products/twins" "$out/"
cp -R "$products"/Loom_*.resources "$out/"
tar -czf "$out.tar.gz" -C Devkit/desktop/dist LoomDesktop
