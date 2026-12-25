# so.sh NAME=COMMIT[+plain] ... : Rust libraries in tree-b, marked unless +plain, into $R/so/NAME; same profile as package.sh
. ~/kit/env.sh; set -e; cd ~/r/tree-b; d=Devkit/gpui/src/desktop
for p in "$@"; do n=${p%%=*}; r=${p#*=}; c=$(git rev-parse "${r%+plain}^{commit}"); git checkout -q -f --detach $c; git clean -fdq Devkit/gpui/src
[ "$r" != "${r%+plain}" ] || { git apply ~/kit/tools/mark-b69.patch; python3 -I ~/kit/tools/shots.py $d/window.rs $d/mod.rs; cp ~/kit/tools/shots.rs $d/shots.rs; }
(cd Devkit/gpui; so=$(CARGO_PROFILE_RELEASE_LTO=thin cargo rustc --release --locked --lib --crate-type cdylib --features capture --message-format=json-render-diagnostics -- -C link-arg=-Wl,-soname,libloom_gpui.so 2>$R/log/so-$n.log | python3 ../desktop/package-library.py libloom_gpui.so); mkdir -p $R/so/$n; cp $so/libloom_gpui.so $R/so/$n/; echo "$n $c" > $R/so/$n/commit)
echo "$n $c built $(date +%T)"; done; echo ALL
