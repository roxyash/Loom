# lib.sh NAME=COMMIT : marked library of COMMIT put beside the Swift program of main
. ~/kit/env.sh; set -e; cd ~/r/tree-base; d=Devkit/gpui/src/desktop; n=${1%%=*}; c=$(git rev-parse "${1#*=}^{commit}")
git diff --quiet e45ad74f $c -- . ':!Devkit/gpui' || { echo "not only Rust differs"; exit 1; }
git checkout -q -f --detach $c; git clean -fdq Devkit/gpui/src
python3 -I ~/kit/mark.py $d/window.rs; python3 -I ~/kit/tools/shots.py $d/window.rs $d/mod.rs; cp ~/kit/tools/shots.rs $d/shots.rs
f=capture; pkg-config --atleast-version=1.0 libpipewire-0.3 && f=$f,pipewire-camera
cd Devkit/gpui; so=$(CARGO_PROFILE_RELEASE_LTO=thin cargo rustc --release --locked --lib --crate-type cdylib --features $f --message-format=json-render-diagnostics -- -C link-arg=-Wl,-soname,libloom_gpui.so 2>$R/log/lib-$n.log | python3 ../desktop/package-library.py libloom_gpui.so)
rm -rf $R/pkg/$n; cp -a $R/pkg/base $R/pkg/$n; cp $so/libloom_gpui.so $R/pkg/$n/; echo "$n $c" > $R/pkg/$n/commit
echo "$n $c mark $(nm $R/pkg/$n/libloom_gpui.so | grep -c loom_flight_mark) $(sha256sum $R/pkg/$n/libloom_gpui.so | cut -c1-12) $(date +%T)"
