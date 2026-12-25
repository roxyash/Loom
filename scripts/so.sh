# so.sh NAME=COMMIT[+plain] ... : Rust libraries in tree-b, marked unless +plain, into $R/so/NAME
. ~/kit/env.sh; set -e; cd ~/r/tree-b; d=Devkit/gpui/src/desktop; f=capture; pkg-config --atleast-version=1.0 libpipewire-0.3 && f=$f,pipewire-camera
for p in "$@"; do n=${p%%=*}; r=${p#*=}; c=$(git rev-parse "${r%+plain}^{commit}")
git diff --quiet bed25979 $c -- . ':!Devkit/gpui' || { echo "$n: not only Rust differs"; exit 1; }
git checkout -q -f --detach $c; git clean -fdq Devkit/gpui/src
[ "$r" != "${r%+plain}" ] || { git apply ~/kit/tools/mark.patch; python3 -I ~/kit/tools/shots.py $d/window.rs $d/mod.rs; cp ~/kit/tools/shots.rs $d/shots.rs; }
(cd Devkit/gpui; so=$(CARGO_PROFILE_RELEASE_LTO=thin cargo rustc --release --locked --lib --crate-type cdylib --features $f --message-format=json-render-diagnostics -- -C link-arg=-Wl,-soname,libloom_gpui.so 2>$R/log/so-$n.log | python3 ../desktop/package-library.py libloom_gpui.so); mkdir -p $R/so/$n; cp $so/libloom_gpui.so $R/so/$n/; echo "$n $c" > $R/so/$n/commit)
echo "$n $c built $(date +%T)"; done; echo ALL
