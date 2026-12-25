# release.sh TREE PKG LIBTREE TEXT : Release of TREE, packed only if its Swift sources are those of tree-six's HEAD and did not change meanwhile
. ~/kit/env.sh; t=$1; [ -z "$(pgrep swift-build)" ] || echo "note: another build runs"; same() { diff -rq $R/tree-six/Devkit/desktop/Sources $R/alt/$t/Devkit/desktop/Sources && diff -rq $R/tree-six/Sources $R/alt/$t/Sources; }
bash ~/kit/sync.sh $t; h=$(git -C $R/tree-six rev-parse --short HEAD); [ -z "$(git -C $R/tree-six status --short -- Sources Devkit/desktop)" ] || { echo "tree-six has changes"; exit 1; }
TAG=$t bash ~/kit/ns.sh $t bash ~/kit/app.sh six; grep "error:" -A3 $R/log/app-$t.log | head -5
[ "$(git -C $R/tree-six rev-parse --short HEAD)" = $h ] && same && bash ~/kit/pack.sh $2 $3 alt$t "$h $4" || echo "NOT PACKED, sources changed"
