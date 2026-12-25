#!/bin/bash
# suite.sh OUT BUNDLE LIB [CLASS...] : every test class of tree-suite in its own process, JOBS at a time, one X display each
export OUT=$1 X=$HOME/r/tree-suite/Devkit/desktop/.build/debug/$2.xctest LD_LIBRARY_PATH=$HOME/r/$3; shift 3; mkdir -p $OUT; export LOOM_HOST_LIBRARY=$LD_LIBRARY_PATH PATH=/opt/swift/usr/bin:$PATH VK_ICD_FILENAMES=$(ls /usr/share/vulkan/icd.d/lvp_icd*.json); unset WAYLAND_DISPLAY
cd ~/r/tree-suite/Devkit/desktop
one() { timeout 900 xvfb-run -a -s '-screen 0 1920x1440x24' $X $1 > $OUT/$1.log 2>&1; echo "$1 rc $? $(grep -E 'Executed' $OUT/$1.log | tail -n1 | sed 's/^\s*//')"; }
export -f one
if [ $# = 0 ]; then $X --list-tests 2>/dev/null | grep -oE '^[A-Za-z0-9_]+\.[A-Za-z0-9_]+/' | tr -d '/' | sort -u; else printf '%s\n' "$@"; fi | xargs -P ${JOBS:-4} -I{} bash -c 'one {}' > $OUT.txt
echo "classes $(wc -l < $OUT.txt), tests $(grep -oE 'Executed [0-9]+' $OUT.txt | awk '{s+=$2} END {print s}'), classes with rc not 0:"; grep -vE "rc 0 .*Executed [1-9]" $OUT.txt
grep -hE "error: " $OUT/*.log | grep -oE "[A-Za-z0-9_]+Tests?\.test[A-Za-z0-9_]+" | sort | uniq -c
