# switch.sh TREE COMMIT NAME : TREE to COMMIT with the marks and the bench window, host library, Release package NAME
. ~/kit/env.sh; set -e; t=$R/tree-$1; git -C $t checkout -q -f --detach $2; rm -f $t/Devkit/gpui/src/desktop/shots.rs; bash ~/kit/marks.sh $t
(flock 9; bash ~/kit/marked.sh $1) 9> $R/marked.lock > $R/log/marked-$3.log 2>&1; bash ~/kit/release.sh $1 $3 > $R/log/release-$3.log 2>&1; tail -n1 $R/log/release-$3.log
