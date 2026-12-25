#!/bin/bash
# build.sh REF NAME : full package.sh package of REF in $R/pkg/NAME, one tree for all, so a second build is incremental
set -e
: "${R:=$HOME/r}"; export PATH=/opt/swift/usr/bin:$HOME/.cargo/bin:$PATH; tree=$R/${TREE:-tree}; mkdir -p $R/pkg $R/log
cd /home/user/Loom; ref=$(git rev-parse "$1^{commit}")
[ -d $tree ] && git -C $tree checkout -q -f --detach $ref || git worktree add -q --detach $tree $ref
cd $tree/Devkit/desktop; ./package.sh > $R/log/package-$2.log 2>&1
rm -rf $R/pkg/$2; cp -a dist/LoomDesktop $R/pkg/$2; echo "$2 $ref" | tee $R/pkg/$2/commit
