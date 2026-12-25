# plain.sh : unmarked host library of tree-test for the Swift tests, and the debug build of the tests beside it
. ~/kit/env.sh; cd $R/tree-test/Devkit/desktop; mkdir -p $R/lib-plain
(cd ../gpui && cargo rustc --release --locked --lib --crate-type cdylib --features capture --message-format=json-render-diagnostics -- -C link-arg=-Wl,-soname,libloom_gpui.so 2>$R/log/plain.log | python3 ../desktop/package-library.py libloom_gpui.so > $R/log/plain.path; cp "$(cat $R/log/plain.path)"/libloom_gpui.so $R/lib-plain/; echo PLAIN $(date +%T))
export LOOM_HOST_LIBRARY=$R/lib-plain; swift build --build-tests -Xswiftc -gnone > $R/log/swift-debug.log 2>&1; echo SWIFT rc $? $(date +%T)
