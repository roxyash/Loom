. ~/kit/env.sh; set -e; cd $R/tree-pkg/Devkit/gpui
b() { cargo rustc --release --locked --lib --crate-type cdylib --features capture -- -C link-arg=-Wl,-soname,libloom_gpui.so; }
b; cp target/release/libloom_gpui.so $R/lib-plain/; echo PLAIN $(date +%T)
cd $R/tree-pkg; ONLY_TREE=1; d=Devkit/gpui/src/desktop; git apply ~/kit/tools/mark.patch; python3 -I ~/kit/tools/shots.py $d/window.rs $d/mod.rs; cp ~/kit/tools/shots.rs $d/shots.rs
cd Devkit/gpui; b; echo MARKED $(date +%T)
