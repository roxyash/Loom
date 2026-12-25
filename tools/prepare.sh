#!/bin/bash
# prepare.sh COMMIT NAME : Release package of COMMIT plus the tick mark and the picture tool (both throwaway) in $R/pkg/NAME
# Run it inside a clone of Loom that has COMMIT. Each NAME has its own tree and build folders, a second run is incremental.
set -e
: "${R:=$HOME/r}"; export R; t=$(cd "$(dirname "$0")" && pwd); ref=$(git rev-parse "$1^{commit}"); tree=$R/tree-$2; mkdir -p "$R/pkg" "$R/log"
if [ -d "$tree" ]; then git -C "$tree" checkout -q -f --detach "$ref"; git -C "$tree" clean -fdq Devkit/gpui/src; else git worktree add -q --detach "$tree" "$ref"; fi
cd "$tree"; d=Devkit/gpui/src/desktop
grep -q loom_flight_mark $d/window.rs || { git apply "$t/mark.patch" 2>/dev/null || git apply "$t/mark-new.patch" 2>/dev/null || git apply "$t/mark-b69.patch"; }
[ -e $d/shots.rs ] || { python3 -I "$t/shots.py" $d/window.rs $d/mod.rs; cp "$t/shots.rs" $d/shots.rs; }
! git merge-base --is-ancestor b692297d "$ref" || grep -q contentSlot Sources/LoomUI/Portable/PortableLayers.swift || git apply "$t/linux-build-5985f907.patch"
git diff --stat; [ "${ONLY_TREE:-}" = 1 ] && exit 0
(cd Devkit/desktop && LOOM_HOST_AVX2=0 ./package.sh) > "$R/log/package-$2.log" 2>&1 || { grep -E "error" -A6 "$R/log/package-$2.log" | head -100; tail -5 "$R/log/package-$2.log"; exit 1; }
rm -rf "$R/pkg/$2"; cp -a Devkit/desktop/dist/LoomDesktop "$R/pkg/$2"; echo "$2 $ref" | tee "$R/pkg/$2/commit"
nm "$R/pkg/$2/libloom_gpui.so" | grep -c loom_flight_mark || echo "the mark has no symbol, callgrind cannot cut the steps: build with CARGO_PROFILE_RELEASE_STRIP=none"
ls -la "$R/pkg/$2"
