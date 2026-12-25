# lib2.sh NAME COMMIT : marked library of COMMIT beside the Swift program of pkg/thread
. ~/kit/env.sh; set -e; cd ~/r/tree-thread; git checkout -q -f --detach $2; python3 -I ~/kit/mark.py Devkit/gpui/src/desktop/window.rs; cd Devkit/gpui
so=$(CARGO_PROFILE_RELEASE_LTO=thin cargo rustc --release --locked --lib --crate-type cdylib --features capture --message-format=json-render-diagnostics -- -C link-arg=-Wl,-soname,libloom_gpui.so 2>$R/log/lib-$1.log | python3 ../desktop/package-library.py libloom_gpui.so)
rm -rf $R/pkg/$1; cp -a $R/pkg/thread $R/pkg/$1; cp $so/libloom_gpui.so $R/pkg/$1/; echo "$1 $(git rev-parse HEAD)" > $R/pkg/$1/commit; echo "LIB $1 mark $(nm $R/pkg/$1/libloom_gpui.so | grep -c loom_flight_mark) $(date +%T)"
