# inc.sh TREE COMMIT NAME : checks COMMIT out in TREE with mark and picture tool, builds library and Swift part side by side, packs it
. ~/v/mine/env.sh; cd $R/tree-$1; [ "$2" = - ] || { git checkout -q -f --detach $2; git clean -fdq Devkit/gpui/src Devkit/desktop/Sources; d=Devkit/gpui/src/desktop
python3 -I ~/kit/tools/mark.py $d/window.rs; python3 -I ~/kit/tools/shots.py $d/window.rs $d/mod.rs; cp ~/kit/tools/shots.rs $d/shots.rs; }
rm -f Devkit/desktop/.build/release.yaml
(cd Devkit/gpui; CARGO_PROFILE_RELEASE_LTO=thin cargo rustc --release --locked --lib --crate-type cdylib --features capture -- -C link-arg=-Wl,-soname,libloom_gpui.so) > $R/log/rust-$3.log 2>&1 & a=$!
(cd Devkit/desktop; export LOOM_HOST_LIBRARY=$R/tree-$1/Devkit/gpui/target/release; swift build -c release --static-swift-stdlib -Xlinker --no-export-dynamic -Xswiftc -use-ld=lld -Xlinker -z -Xlinker nostart-stop-gc -Xlinker -z -Xlinker pack-relative-relocs) > $R/log/swift-$3.log 2>&1 & b=$!
wait $a; ra=$?; wait $b; rb=$?; echo "rust $ra swift $rb"; grep -hE "^error|error:" -A8 $R/log/rust-$3.log $R/log/swift-$3.log | head -60
[ $ra$rb = 00 ] && bash ~/v/mine/pack.sh $1 $3 "$4"; echo DONE
