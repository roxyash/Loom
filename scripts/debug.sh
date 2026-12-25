. ~/kit/env.sh; cd $R/tree-$1/Devkit/desktop; export LOOM_HOST_LIBRARY=$R/lib-plain
swift build --build-tests -Xswiftc -gnone; echo rc $? $(date +%T)
