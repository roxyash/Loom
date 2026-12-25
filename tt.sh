#!/bin/bash
# tt.sh TRY CLASS... : each test of the classes in its own process with the fast library, JOBS at a time, one X display for all
. ~/kit/env.sh; export TRY=$1 VK_ICD_FILENAMES=/usr/share/vulkan/icd.d/lvp_icd.json O=$R/tt-$1; shift; unset WAYLAND_DISPLAY; mkdir -p $O; cd $R/tree-probe/Devkit/desktop; export X=$(ls -d ~/r/debug-probe/debug/*PackageTests.xctest)
cat > $O/one.sh <<'X'
f=$O/$(echo $1 | tr '/.' '__').log; LD_PRELOAD=$HOME/r/gpui-trace/target/release/libloom_gpui.so timeout 600 $X LoomDesktopTests.$1 > $f 2>&1; echo "$1 rc $? $(grep Executed $f | tail -n1 | sed 's/^\s*//')"; grep -oE "error: .*" $f | cut -c1-200 | head -3
X
for c in "$@"; do case $c in */*) echo $c;; *) grep -oE "func test[A-Za-z0-9]+" Tests/LoomDesktopTests/$c.swift | sed "s/func /$c\//";; esac; done > $O/list
xvfb-run -a xargs -a $O/list -P ${JOBS:-3} -I{} bash $O/one.sh {}
