#!/bin/bash
# variants.sh : the Rust variants one after the other, each in a folder of its own, thin LTO unless the variant says so
export R=$HOME/r BASE=main; cd ~/v; say() { echo "$(date -u +%H:%M:%S) $*"; }
run() { n=$1; shift; [ -e $R/pkg/main-$n ] && return; say start $n; scripts/library.sh "$n" "$@"; rm -rf $R/lib-$n/x86_64-unknown-linux-gnu/release/deps; }
some='--config profile.release.package.wgpu.opt-level="s"'; for c in wgpu-core wgpu-hal naga ash x11rb x11rb-protocol wayland-client wayland-backend wayland-protocols xkbcommon calloop polling; do grep -q "^name = \"$c\"$" $R/tree2/Devkit/gpui/Cargo.lock && some+=" --config profile.release.package.$c.opt-level=\"s\""; done; echo "$some"
run cgu1 CARGO_PROFILE_RELEASE_CODEGEN_UNITS=1
CONFIG="$some" run some-s
run all-s CARGO_PROFILE_RELEASE_OPT_LEVEL=s
run opt2 CARGO_PROFILE_RELEASE_OPT_LEVEL=2
run fat CARGO_PROFILE_RELEASE_CODEGEN_UNITS=1 CARGO_PROFILE_RELEASE_LTO=fat
LINK="-C link-arg=-Wl,--icf=safe" run icf
LINK="-C link-arg=-Wl,-z,keep-text-section-prefix" run prefix
say done
