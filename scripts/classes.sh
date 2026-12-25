# classes.sh TREE LIB TAG JOBS TEST... : each test (Class or Class/name) in a process of its own, JOBS at a time
. ~/kit/env.sh; cd $R/tree-$1/Devkit/desktop; export LD_LIBRARY_PATH=$R/$2 VK_ICD_FILENAMES=$(ls /usr/share/vulkan/icd.d/lvp_icd*.json | head -1); out=$R/suite/$3; jobs=$4; shift 4; mkdir -p $out
[ -e /tmp/.X99-lock ] || (Xvfb :99 -screen 0 1920x1440x24 >/dev/null 2>&1 &); export DISPLAY=:99
export out b=$PWD/$(ls -d .build/debug/*PackageTests.xctest)
printf '%s\n' "$@" | xargs -P $jobs -I{} bash -c 'f=$out/$(echo {} | tr / .).log; timeout 1500 $b LoomDesktopTests.{} > $f 2>&1; echo "{} rc $? $(grep Executed $f | tail -1)"'
