# onlylib.sh COMMIT NAME PROGRAM : marked library of COMMIT beside the Swift program of the package PROGRAM
. ~/kit/env.sh; set -e; cd /home/user/Loom; t=$R/tree-$2; [ -d $t ] || git worktree add -q --detach $t $1; cd $t; git checkout -q -f --detach $1; d=Devkit/gpui/src/desktop
grep -q loom_flight_mark $d/window.rs || { python3 -I ~/kit/mark.py $d/window.rs; python3 -I ~/kit/tools/shots.py $d/window.rs $d/mod.rs; cp ~/kit/tools/shots.rs $d/shots.rs; }
export CARGO_TARGET_DIR=$R/target-rel CARGO_PROFILE_RELEASE_LTO=thin; cd Devkit/gpui
so=$(cargo rustc --release --locked --lib --crate-type cdylib --features capture --message-format=json-render-diagnostics -- -C link-arg=-Wl,-soname,libloom_gpui.so 2>$R/log/lib-$2.log | python3 ../desktop/package-library.py libloom_gpui.so)
rm -rf $R/pkg/$2; cp -a $R/pkg/$3 $R/pkg/$2; cp $so/libloom_gpui.so $R/pkg/$2/; echo "$2 $1" > $R/pkg/$2/commit
echo "DONE $2 mark $(nm $R/pkg/$2/libloom_gpui.so | grep -c loom_flight_mark) $(sha256sum $R/pkg/$2/libloom_gpui.so | cut -c1-12) $(date +%T)"
