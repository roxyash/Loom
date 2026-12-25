# build.sh : package of the base (marked), then the marked library of the change beside the same Swift program; only Rust differs
. ~/kit/env.sh; set -e; cd /home/user/Loom; [ -d $R/tree-base ] || git worktree add -q --detach $R/tree-base e45ad74f
cd $R/tree-base; d=Devkit/gpui/src/desktop
python3 -I ~/kit/mark.py $d/window.rs; python3 -I ~/kit/tools/shots.py $d/window.rs $d/mod.rs; cp ~/kit/tools/shots.rs $d/shots.rs
(cd Devkit/desktop && ./package.sh) > $R/log/package-base.log 2>&1
mkdir -p $R/pkg; rm -rf $R/pkg/base; cp -a Devkit/desktop/dist/LoomDesktop $R/pkg/base; echo "base e45ad74f" > $R/pkg/base/commit; echo BASE $(date +%T)
bash ~/kit/lib.sh send=check-send-1 && echo LIB done
