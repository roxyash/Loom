#!/bin/bash
# guards.sh OUT FILTERS NUMBER... : the test binary of the guard build once per number with LOOM_GUARD=number, PAR at once; names the tests that notice
export PATH=/opt/swift/usr/bin:$PATH GPUI_RENDERER=wgpu VK_ICD_FILENAMES=$(ls /usr/share/vulkan/icd.d/lvp_icd*.json) LD_LIBRARY_PATH=/root/r/target-guards/debug
export OUT=$1 FILTERS=$2; shift 2; mkdir -p $OUT; cd ~/r/guards/Devkit/desktop; export BIN=$(find $PWD/.build/ -name LoomDesktopPackageTests.xctest -type f | head -1)
one() { LOOM_GUARD=$1 timeout 600 xvfb-run -a -s "-screen 0 1920x1440x24" $BIN "$FILTERS" > $OUT/$1.log 2>&1; rc=$?
  names=$(grep -hoE "'[A-Za-z]+\.[A-Za-z]+' failed" $OUT/$1.log | tr -d "'" | sed 's/ failed//' | sort -u | paste -sd' '); echo "$1 rc $rc ${names:-$([ $rc = 0 ] && echo NOBODY || echo CRASH: $(grep -E 'Fatal|started' $OUT/$1.log | tail -1 | cut -c1-120))}"; }
export -f one; printf '%s\n' "$@" | xargs -P ${PAR:-3} -I{} bash -c 'one {}' | tee -a $OUT/table.txt
