#!/bin/bash
# make.sh NAME COMMIT : marked library of COMMIT (only Rust may differ from mix) built in tree-b, package NAME
. ~/kit/env.sh; cd ~/r/tree-b; git diff --quiet origin/check-mix-1 $2 -- . ':!Devkit/gpui' || { echo "not only Rust differs"; exit 1; }
git checkout -q -f --detach $2; git clean -fdq Devkit/gpui/src; bash ~/kit/fast.sh $1 tree-b
