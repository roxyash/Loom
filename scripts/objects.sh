# objects.sh TREE : only the Swift objects of the Release program (no link), so it can run beside the host library
. ~/kit/env.sh; cd $R/tree-$1/Devkit/desktop; mkdir -p $R/lib-$1; export LOOM_HOST_LIBRARY=$R/lib-$1
swift build -c release --target LoomDesktop --static-swift-stdlib -Xlinker --no-export-dynamic -Xswiftc -use-ld=lld -Xlinker -z -Xlinker nostart-stop-gc -Xlinker -z -Xlinker pack-relative-relocs; echo rc $? $(date +%T)
