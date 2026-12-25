# rows-packs.sh : waits for the package of main, then builds the one of check-rows-1 in the same tree
. ~/kit/env.sh; cd /home/user/Loom; until [ -e $R/pkg/main/commit ] || ! pgrep -f 'tools/prepare.sh up/main' >/dev/null; do sleep 5; done
[ -e $R/pkg/main/commit ] || { echo "main failed"; tail -5 $R/log/prepare-main.out; exit 1; }
sleep 2; ln -sfn $R/tree-main $R/tree-rows; bash ~/kit/tools/prepare.sh 30089c56 rows > $R/log/prepare-rows.out 2>&1; echo "rows rc $? $(date +%T)"; cat $R/pkg/*/commit; for p in main rows; do sha256sum $R/pkg/$p/LoomDesktop $R/pkg/$p/libloom_gpui.so | cut -c1-90; done
