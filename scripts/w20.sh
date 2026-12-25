. ~/kit/env.sh; W=dc387e29
until ! pgrep -f "kit/dbg.sh mut18" > /dev/null; do sleep 1; done
cd $R; [ -d tree-w20 ] || git -C /home/user/Loom worktree add -q --detach $R/tree-w20 $W; bash ~/kit/plain.sh tree-w20 > $R/log/plain-w20.log 2>&1; mkdir -p $R/lib-w20; cp $R/lib-tree-w20/libloom_gpui.so $R/lib-w20/; cp $R/lib-w20/libloom_gpui.so $R/lib-plain/
cd $R/tree-test; git checkout -q -f --detach $W; bash ~/kit/dbg.sh w20 > $R/log/dbg-w20.log 2>&1; cp Devkit/desktop/.build/debug/LoomDesktop $R/bundle-w20/; echo compiled
