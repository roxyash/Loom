# tr.sh TEST... : last step only, with the trace, side by side
. ~/kit/env.sh; export CARRY_LAST=1 LD_LIBRARY_PATH=$R/lib-tree-trace VK_ICD_FILENAMES=$(ls /usr/share/vulkan/icd.d/lvp_icd*.json | head -1); cd $R/tree-test/Devkit/desktop; mkdir -p $R/tr
printf '%s\n' "$@" | xargs -P 3 -I{} bash -c '$R/bundle-trace/LoomDesktopPackageTests.xctest LoomDesktopTests.SceneCarryTests/{} > $R/tr/{}.log 2>&1'
for t in "$@"; do echo "=== $t"; grep -E 'error:|Executed' $R/tr/$t.log | sed -E 's/.*error: [^:]* : //' | sort | uniq -c | head -8 | cut -c1-200; done
