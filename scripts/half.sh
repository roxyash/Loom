# half.sh CLASS... : do these classes before it make the test move nothing?
. ~/kit/env.sh; cd $R/tree-port/Devkit/desktop; export LD_LIBRARY_PATH=$R/lib-port VK_ICD_FILENAMES=$(ls /usr/share/vulkan/icd.d/lvp_icd*.json | head -1)
b=$(ls -d .build/debug/*PackageTests.xctest); T=LoomDesktopTests.SceneCarryTests/testAViewThatIsLetGoWhileItFliesIsGone
o=$(timeout 600 $b $(printf 'LoomDesktopTests.%s,' "$@")$T 2>&1); echo "$# classes ($1 .. ${@: -1}): $(echo "$o" | grep -aq "IsGone : XCT" && echo LEAK || echo clean) $(echo "$o" | grep -a Executed | tail -1)"
