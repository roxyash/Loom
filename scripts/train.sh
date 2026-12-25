#!/bin/bash
# train.sh PACKAGE OUT SCENE... : plays each scene of an instrumented package once, one after the other, raw profiles in OUT. The marker of the profile runtime is set before the start: else it calls setenv, the environment moves, and Swift, which finds argc and argv in front of it, sees no arguments
R=$HOME/r; pkg=$1; out=$2; shift 2; mkdir -p $out; export DISPLAY=${DISPLAY:-:80} VK_ICD_FILENAMES=/usr/share/vulkan/icd.d/lvp_icd.json GPUI_RENDERER=wgpu; unset WAYLAND_DISPLAY
for scene in "$@"; do rm -f $out/$scene-*.profraw
  __LLVM_PROFILE_RT_INIT_ONCE=1 LLVM_PROFILE_FILE="$out/$scene-%m.profraw" timeout 600 $R/pkg/$pkg/LoomDesktop --bench $scene --frames 240 --json $out/$scene.json > $out/$scene.log 2>&1 & p=$!
  while kill -0 $p 2>/dev/null; do w=$(xdotool search --onlyvisible --name "$scene" 2>/dev/null | tail -1); [ -n "$w" ] && [ "$(xdotool getwindowfocus 2>/dev/null)" != "$w" ] && xdotool windowfocus $w 2>/dev/null; sleep 0.5; done
  wait $p; echo "$scene rc $? $(ls -la $out/$scene-*.profraw | awk '{print $5}' | tr '\n' ' ')"
done
