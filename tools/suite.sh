#!/bin/bash
# suite.sh OUT CLASSFILE [PARTS]: classes of LoomDesktopTests, PARTS processes at once, the test binary called directly because SwiftPM holds a lock
export PATH=/opt/swift/usr/bin:$PATH GPUI_RENDERER=wgpu VK_ICD_FILENAMES=$(ls /usr/share/vulkan/icd.d/lvp_icd*.json)
export LD_LIBRARY_PATH=${LIB:-/root/r/target-test/debug}
out=$1; classes=$2; n=${3:-4}; mkdir -p $out; rm -f $out/*; cd ${TREE:-~/r/edit}/Devkit/desktop; bin=$(find $PWD/.build/ -name LoomDesktopPackageTests.xctest -type f | head -1)
for k in $(seq 0 $((n - 1))); do
  list=$(awk -v k=$k -v n=$n 'NR % n == k {print "LoomDesktopTests." $0}' $classes | paste -sd,)
  xvfb-run -a -s "-screen 0 1920x1440x24" timeout 3000 $bin "$list" > $out/part$k.log 2>&1 &
done
wait
grep -hE "error:|Executed .* tests|Fatal error|rashed" $out/*.log | cut -c1-260 | sort | uniq -c | sort -rn | head -60
