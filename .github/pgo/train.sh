#!/usr/bin/env bash
set -euo pipefail
program=$(realpath "$1") out=$(realpath -m "$2") display=:77
mkdir -p "$out"
measured=" search-typing media-grid-fling media-grid-zoom chat-fling-live sticker-grid-fling chat-stream-burst "
Xvfb $display -screen 0 2560x1440x24 >/dev/null 2>&1 &
screen=$!
trap 'kill $screen' EXIT
sleep 2
export DISPLAY=$display VK_ICD_FILENAMES=${VK_ICD_FILENAMES:-$(ls /usr/share/vulkan/icd.d/lvp_icd*.json | head -1)}
unset WAYLAND_DISPLAY
failed=0
for file in Benchmarks/LoomLayoutBench/Scenes/Scenarios/*.loom; do
    scene=$(basename "$file" .loom)
    [[ $scene == kit || $measured == *" $scene "* ]] && continue
    began=$(date +%s) status=0
    LLVM_PROFILE_FILE="$out/$scene-%p-%m.profraw" timeout 600 "$program" --bench "$scene" --frames 240 --json "$out/$scene.json" >"$out/$scene.log" 2>&1 &
    process=$!
    for attempt in $(seq 100); do
        kill -0 $process 2>/dev/null || break
        window=$(xdotool search --name "$scene" 2>/dev/null | tail -1) || true
        [[ -n $window ]] && xdotool windowfocus "$window" 2>/dev/null && break
        sleep 0.1
    done
    wait $process || status=$?
    echo "$scene: exit $status, $(($(date +%s) - began)) s, $(ls "$out/$scene"-*.profraw 2>/dev/null | wc -l) profile"
    if [[ $status != 0 ]]; then failed=$((failed + 1)); tail -3 "$out/$scene.log"; fi
done
echo "scenes with an error: $failed"
