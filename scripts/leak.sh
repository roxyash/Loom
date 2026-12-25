. ~/kit/env.sh; cd $R/tree-port/Devkit/desktop; export LD_LIBRARY_PATH=$R/lib-port VK_ICD_FILENAMES=$(ls /usr/share/vulkan/icd.d/lvp_icd*.json | head -1)
export b=$PWD/$(ls -d .build/debug/*PackageTests.xctest) T=LoomDesktopTests.SceneCarryTests/testAViewThatIsLetGoWhileItFliesIsGone
grep Started -c /dev/null; grep -oE "Test Suite '[A-Za-z0-9]+' started" $R/suite/port3/n1.ab.log | cut -d"'" -f2 | grep -v "Selected\|debug" | awk '/SceneCarryTests/{exit}{print}' > $R/before.txt; wc -l < $R/before.txt
xargs -a $R/before.txt -P 3 -I{} bash -c 'o=$(timeout 300 $b LoomDesktopTests.{},$T 2>&1); echo "$o" | grep -aq "SceneCarryTests.testAViewThatIsLetGoWhileItFliesIsGone.* : XCT" && echo "LEAK {}"; true'
echo done
