#!/bin/bash
# suite.sh OUT: all classes of LoomDesktopTests in four processes, takes the debug build that is there
export PATH=/opt/swift/usr/bin:$PATH GPUI_RENDERER=wgpu VK_ICD_FILENAMES=$(ls /usr/share/vulkan/icd.d/lvp_icd*.json)
export LOOM_HOST_LIBRARY=${LIB:-/root/r/target-test/debug} LD_LIBRARY_PATH=${LIB:-/root/r/target-test/debug}
out=$1; mkdir -p $out; rm -f $out/*; cd ${TREE:-~/r/edit}/Devkit/desktop
for k in 0 1 2 3; do
  list=$(awk -v k=$k 'NR % 4 == k' ~/r/classes | paste -sd'|')
  Xvfb :$((70 + k)) -screen 0 1920x1440x24 > /dev/null 2>&1 & 
  DISPLAY=:$((70 + k)) timeout 3000 swift test --skip-build --filter "LoomDesktopTests\.($list)/" > $out/part$k.log 2>&1 &
  pids="$pids $!"
done
wait $pids; pkill -f "Xvfb :7[0-3] "
grep -hE "error:|Executed .* tests|Fatal error" $out/*.log | cut -c1-260 | sort | uniq -c | sort -rn | head -60
