. ~/kit/env.sh; cd $R/${1:-tree-test}/Devkit/desktop; export LOOM_HOST_LIBRARY=$R/lib-plain
swift build --build-tests -Xswiftc -gnone; echo rc $? $(date +%T)
