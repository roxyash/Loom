#!/bin/bash
# go.sh NAME REF: build REF as NAME, then count and pictures of media-grid-fling side by side
export R=~/r PATH=/opt/swift/usr/bin:$PATH CARGO_PROFILE_RELEASE_STRIP=none; ln -sfn ~/r/tree-main ~/r/tree-$1; cd /home/user/Loom
[ "$2" = - ] || ~/kit/tools/prepare.sh $2 $1 > ~/r/prepare-$1.out 2>&1
[ "$2" = - ] || while pgrep -f tools/prepare.sh > /dev/null; do sleep 1; done
[ -e ~/r/pkg/$1/commit ] || exit 1
KEEP=all JOBS=1 ~/kit/tools/count.sh $1:media-grid-fling > ~/r/count-$1.log 2>&1 &
~/kit/tools/against.sh media-grid-fling - $1 > ~/r/pair-$1.log 2>&1
wait; echo done >> ~/r/count-$1.log
