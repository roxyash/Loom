# rows-test.sh BUNDLE TAG JOBS TEST... : each test (Class or Class/name) in a process of its own, from the bundle
. ~/kit/env.sh; cd $R/tree-fix/Devkit/desktop; export LD_LIBRARY_PATH=$R/lib-main VK_ICD_FILENAMES=$(ls /usr/share/vulkan/icd.d/lvp_icd*.json | head -1); b=$R/bundle-$1/LoomDesktopPackageTests.xctest out=$R/suite/$2; j=$3; shift 3; mkdir -p $out
export b out; printf '%s\n' "$@" | xargs -P $j -I{} bash -c 'f=$out/$(echo {} | tr / .).log; $b LoomDesktopTests.{} > $f 2>&1; echo "{} rc $? $(grep Executed $f | tail -1)"'
