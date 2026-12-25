# debug.sh NAME : debug build of tree-NAME with its tests, scratch folder ~/r/debug-NAME
. ~/kit/env.sh; cd ~/r/tree-$1/Devkit/desktop; export LOOM_HOST_LIBRARY=$R/tree-$1/Devkit/gpui/target/release; s=$SECONDS
swift build --build-tests --scratch-path ~/r/debug-$1 > ~/r/log/debug-$1.log 2>&1; echo "debug $1 rc $? $((SECONDS-s)) s"; grep -E "error:" ~/r/log/debug-$1.log | sort -u | head -20
