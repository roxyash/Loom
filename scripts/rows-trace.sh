# rows-trace.sh TREE LIB : probe pictures and trace of the three ways (reused, painted, 1000 high)
. ~/kit/env.sh; cd $R/tree-$1/Devkit/desktop; b=$(ls -d .build/debug/*PackageTests.xctest | head -1); o=$R/probe-$1; rm -rf $o; mkdir -p $o
export LD_LIBRARY_PATH=$R/$2 VK_ICD_FILENAMES=$(ls /usr/share/vulkan/icd.d/lvp_icd*.json | head -1) PROBE=$o ROWTRACE=1
timeout 110 $b LoomDesktopTests.ProbeTests/testProbe > $o/log 2>&1; echo rc $?; grep -E 'error|Executed' $o/log | tail -4
python3 -I ~/kit/rows-truth.py $o
