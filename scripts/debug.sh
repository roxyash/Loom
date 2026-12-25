. ~/kit/env.sh; cd $R/tree-$1/Devkit/desktop; export LOOM_HOST_LIBRARY=${2:-$R/lib-plain}
swift build --build-tests -Xswiftc -gnone > $R/log/debug-$1.log 2>&1; echo rc $? $(date +%T); grep -E "error|Compiling|Build complete" $R/log/debug-$1.log | grep -E "error|Build complete" | sort -u | head -40; tail -2 $R/log/debug-$1.log
