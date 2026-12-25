#!/bin/bash
# t.sh NAME TRY TEST... : tests of ~/r/debug-NAME, each argument (Class or Class/test) in its own process, 3 at a time, with TRY set
export N=$1 TRY=$2; shift 2; . ~/kit/env.sh; export LOOM_HOST_LIBRARY=$R/tree-$N/Devkit/gpui/target/release VK_ICD_FILENAMES=$(ls /usr/share/vulkan/icd.d/lvp_icd*.json | head -1) O=$R/t-$N; unset WAYLAND_DISPLAY; mkdir -p $O; cd $R/tree-$N/Devkit/desktop; export X=$(ls -d ~/r/debug-$N/debug/*PackageTests.xctest)
one() { f=$O/$(echo $1 | tr '/.' '__')-$TRY.log; timeout ${LIMIT:-900} xvfb-run -a -s '-screen 0 1920x1440x24' $X LoomDesktopTests.$1 > $f 2>&1; echo "$1 rc $? $(grep Executed $f | tail -n1 | sed 's/^\s*//')"; grep -oE "error: .*" $f | cut -c1-220 | head -${E:-6}; }
export -f one; printf '%s\n' "$@" | xargs -P ${JOBS:-3} -I{} bash -c 'one {}'
