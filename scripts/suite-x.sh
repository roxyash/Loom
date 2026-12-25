#!/bin/bash
# suite.sh OUT [CLASS...] : every test class of the LoomDesktop package in its own process, 4 at a time, one X display for each worker
export OUT=$1; shift; mkdir -p $OUT; export LOOM_HOST_LIBRARY=$HOME/r/lib-clean PATH=/opt/swift/usr/bin:$PATH VK_ICD_FILENAMES=$(ls /usr/share/vulkan/icd.d/lvp_icd*.json); unset WAYLAND_DISPLAY
cd ${D:-~/r/clean}/Devkit/desktop; export X=$PWD/$(ls -d .build/debug/*.xctest)
one() { timeout 900 xvfb-run -a -s '-screen 0 1920x1440x24' $X $1 > $OUT/$1.log 2>&1; echo "$1 rc $? $(grep -E 'Executed' $OUT/$1.log | tail -n1 | sed 's/^\s*//')"; }
export -f one
if [ $# = 0 ]; then $X --list-tests 2>/dev/null | grep -oE '^[A-Za-z0-9_]+\.[A-Za-z0-9_]+/' | tr -d '/' | sort -u; else printf '%s\n' "$@"; fi | xargs -P ${JOBS:-4} -I{} bash -c 'one {}' > $OUT.txt
echo "classes $(wc -l < $OUT.txt), tests $(grep -oE 'Executed [0-9]+' $OUT.txt | awk '{s+=$2} END {print s}'), classes with rc not 0:"; grep -vE "rc 0 .*Executed [1-9]" $OUT.txt
