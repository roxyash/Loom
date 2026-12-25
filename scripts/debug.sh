# debug.sh TREE : debug build of the Swift tests
. ~/kit/env.sh; cd $R/$1; grep -q contentSlot Sources/LoomUI/Portable/PortableLayers.swift || git apply ~/kit/tools/linux-build-5985f907.patch; cd Devkit/desktop; export LOOM_HOST_LIBRARY=$R/lib-plain
nice -n 10 swift build --build-tests -Xswiftc -gnone > $R/log/debug-$1.log 2>&1; echo "DEBUG $1 rc $? $(date +%T)" >> $R/log/debug-$1.log
