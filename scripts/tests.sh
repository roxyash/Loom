# tests.sh DIR TAG : debug build with tests of the package in DIR of tree-six
. ~/kit/env.sh; cd $R/tree-six/$1; export LOOM_HOST_LIBRARY=$R/tree-six/Devkit/gpui/target/release; s=$SECONDS
swift build --build-tests -Xswiftc -gnone > $R/log/$2.log 2>&1; echo "$2 rc $? $((SECONDS-s)) s"; grep "error:" -A3 $R/log/$2.log | head -20
