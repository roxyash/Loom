#!/bin/bash
# scenes.sh SCENE... : pictures (main main+ carry) and counts (main twice, carry) of each scene, commit and push after every scene
L=${L:?short commit of the carry package}; : "${R:=$HOME/r}"; export R; v=$(cd "$(dirname "$0")" && pwd); mkdir -p $v/frames $v/shots $v/counts
for s in "$@"; do
  $HOME/kit/tools/pair.sh $s - main main+ carry > $v/shots/$s-${L}.txt 2>&1
  JOBS=3 $HOME/kit/tools/count.sh main:$s main:$s:AGAIN=1 carry:$s > $v/counts/$s-${L}.txt 2>&1
  python3 -I $v/steps.py $R/cg/main-$s $R/cg/main-$s-AGAIN_1 $R/cg/carry-$s >> $v/counts/$s-${L}.txt 2>&1
  for p in main carry; do cp $R/cg/$p-$s/frames.json $v/frames/$p-$s-${L}.json; done; cp $R/cg/main-$s-AGAIN_1/frames.json $v/frames/main-again-$s-${L}.json
  (cd $v && $HOME/commit.sh "$s: pictures and counts of ${L} against main bed25979" && git pull -q --rebase origin verify-carry && git push -q origin verify-carry)
done
