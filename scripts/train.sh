#!/bin/bash
# train.sh PACKAGE OUT SCENE... : plays each scene of an instrumented package once, one after the other, raw profiles in OUT
R=$HOME/r; pkg=$1; out=$2; shift 2; mkdir -p $out; export DISPLAY=${DISPLAY:-:80} VK_ICD_FILENAMES=/usr/share/vulkan/icd.d/lvp_icd.json GPUI_RENDERER=wgpu; unset WAYLAND_DISPLAY
for scene in "$@"; do rm -f $out/$scene-*.profraw
  LLVM_PROFILE_FILE="$out/$scene-%m.profraw" timeout 600 $R/pkg/$pkg/LoomDesktop --bench $scene --frames 240 --json $out/$scene.json > $out/$scene.log 2>&1 & p=$!
  for i in $(seq 100); do kill -0 $p 2>/dev/null || break; w=$(xdotool search --name "$scene" 2>/dev/null | tail -1); [ -n "$w" ] && xdotool windowfocus $w 2>/dev/null && break; sleep 0.1; done
  wait $p; echo "$scene rc $? $(ls -la $out/$scene-*.profraw | awk '{print $5}' | tr '\n' ' ')"
done
