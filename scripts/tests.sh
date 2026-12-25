# tests.sh TREE COMMIT : library and debug test bundle of COMMIT
. ~/v/mine/env.sh; cd $R/tree-$1; git checkout -q -f --detach $2; git clean -fdq Devkit/gpui/src Devkit/desktop/Sources Devkit/desktop/Tests
(cd Devkit/gpui; CARGO_PROFILE_RELEASE_LTO=thin cargo rustc --release --locked --lib --crate-type cdylib --features capture -- -C link-arg=-Wl,-soname,libloom_gpui.so) > $R/log/rust-tests.log 2>&1; ra=$?
mkdir -p $R/lib-tests; cp Devkit/gpui/target/release/libloom_gpui.so $R/lib-tests/
cd Devkit/desktop; export LOOM_HOST_LIBRARY=$R/lib-tests; swift build --build-tests -Xswiftc -gnone > $R/log/tests.log 2>&1; echo "rust $ra tests $?"; grep -E "error:" -A6 $R/log/tests.log | head -40; echo DONE
