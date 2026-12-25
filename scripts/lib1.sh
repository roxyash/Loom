# lib1.sh COMMIT NAME : marked library of COMMIT beside the Swift program of pkg/all0 (built in tree-all0, whose dependencies are ready); only Devkit/gpui may differ
. ~/kit/env.sh; set -e; cd $R/tree-all0; d=Devkit/gpui/src/desktop; c=$(git rev-parse "$1^{commit}")
git diff --quiet check-all-0 $c -- . ':!Devkit/gpui' ':!Devkit/desktop/Tests' || { echo "not only Rust differs"; exit 1; }
git checkout -q -f --detach $c; git clean -fdq Devkit/gpui/src
python3 -I ~/kit/tools/mark.py $d/window.rs; python3 -I ~/kit/tools/shots.py $d/window.rs $d/mod.rs; cp ~/kit/tools/shots.rs $d/shots.rs
cd Devkit/gpui; so=$(CARGO_PROFILE_RELEASE_LTO=thin cargo rustc --release --locked --lib --crate-type cdylib --features capture --message-format=json-render-diagnostics -- -C link-arg=-Wl,-soname,libloom_gpui.so 2>$R/log/lib-$2.log | python3 ../desktop/package-library.py libloom_gpui.so)
rm -rf $R/pkg/$2; cp -a $R/pkg/all0 $R/pkg/$2; cp $so/libloom_gpui.so $R/pkg/$2/; echo "$2 $c" > $R/pkg/$2/commit
echo "$2 $c mark $(nm $R/pkg/$2/libloom_gpui.so | grep -c loom_flight_mark) $(sha256sum $R/pkg/$2/libloom_gpui.so | cut -c1-12) $(date +%T)"
