# sys.sh COMMIT NAME : complete marked package of COMMIT (Swift program and library)
. ~/kit/env.sh; set -e; cd /home/user/Loom; t=$R/tree-$2; [ -d $t ] || git worktree add -q --detach $t $1; cd $t; git checkout -q -f --detach $1; d=Devkit/gpui/src/desktop
grep -q loom_flight_mark $d/window.rs || { python3 -I ~/kit/mark.py $d/window.rs; python3 -I ~/kit/tools/shots.py $d/window.rs $d/mod.rs; cp ~/kit/tools/shots.rs $d/shots.rs; }
export CARGO_TARGET_DIR=$R/target-rel; (cd Devkit/desktop && ./package.sh) > $R/log/package-$2.log 2>&1 || { echo "DONE $2 failed"; exit 1; }
rm -rf $R/pkg/$2; cp -a Devkit/desktop/dist/LoomDesktop $R/pkg/$2; echo "$2 $1" > $R/pkg/$2/commit; echo "DONE $2 $(date +%T)"
