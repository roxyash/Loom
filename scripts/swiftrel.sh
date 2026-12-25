. ~/kit/env.sh; cd $R/tree-$1/Devkit/desktop; export LOOM_HOST_LIBRARY=$R/tree-$1/Devkit/gpui/target/release
nice swift build -c release --static-swift-stdlib -Xlinker --no-export-dynamic -Xswiftc -use-ld=lld -Xlinker -z -Xlinker nostart-stop-gc -Xlinker -z -Xlinker pack-relative-relocs > $R/log/swiftrel-$1.log 2>&1; echo "rc $? $(date +%T)" >> $R/log/swiftrel-$1.log
