. ~/kit/env.sh; until [ -e ~/r/log/three.out ]; do sleep 3; done
one() { cd $R/tree-base; d=Devkit/gpui/src/desktop; git checkout -q -f --detach $1; git clean -fdq Devkit/gpui/src; python3 -I ~/kit/mark.py $d/window.rs; python3 -I ~/kit/tools/shots.py $d/window.rs $d/mod.rs; cp ~/kit/tools/shots.rs $d/shots.rs; }
set -e
one e1558cb1; (cd Devkit/desktop && ./package.sh) > $R/log/package-main.log 2>&1
rm -rf $R/pkg/main; cp -a Devkit/desktop/dist/LoomDesktop $R/pkg/main; echo "main e1558cb1" > $R/pkg/main/commit; echo MAIN $(date +%T)
one origin/check-late-0; cd Devkit/gpui
so=$(CARGO_PROFILE_RELEASE_LTO=thin cargo rustc --release --locked --lib --crate-type cdylib --features capture --message-format=json-render-diagnostics -- -C link-arg=-Wl,-soname,libloom_gpui.so 2>$R/log/lib-late.log | python3 ../desktop/package-library.py libloom_gpui.so)
rm -rf $R/pkg/late; cp -a $R/pkg/main $R/pkg/late; cp $so/libloom_gpui.so $R/pkg/late/; echo "late 39928b99" > $R/pkg/late/commit; echo LATE $(date +%T)
cd ~; JOBS=4 bash ~/kit/tools/count.sh main:chat-fling-live main:chat-fling-live:AGAIN=1 late:chat-fling-live late:chat-fling-live:AGAIN=1 > $R/log/countlate.out 2>&1
JOBS=4 bash ~/kit/tools/pair.sh chat-fling-live - main main+ late > $R/log/pictureslate.out 2>&1
