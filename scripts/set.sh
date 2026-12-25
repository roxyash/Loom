# set.sh TREE COMMIT : checks COMMIT out in TREE with mark and picture tool
. ~/v/mine/env.sh; cd $R/tree-$1; git checkout -q -f --detach $2; git clean -fdq Devkit/gpui/src Devkit/desktop/Sources; d=Devkit/gpui/src/desktop
python3 -I ~/kit/tools/mark.py $d/window.rs; python3 -I ~/kit/tools/shots.py $d/window.rs $d/mod.rs; cp ~/kit/tools/shots.rs $d/shots.rs; git log -1 --format=%h
