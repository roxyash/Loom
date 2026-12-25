#!/bin/bash
# miss.sh PACKAGE... : cache.sh media-grid-fling 20 5 for each package, two at a time, one line per package: instructions and misses of 2 MB per step, main thread
export R=~/r NB=~/nat/Benchmarks/NativeBaseline; cd ~/v; . scripts/sides.sh
i=0; for p in "$@"; do scripts/cache.sh media-grid-fling 20 5 "$p=$R/pkg/$p/LoomDesktop" & i=$((i + 1)); [ $((i % ${JOBS:-2})) = 0 ] && wait; done; wait
for p in "$@"; do f=$(ls -S $R/cache/media-grid-fling-20-$p.cg-01 2>/dev/null || ls $R/cache/media-grid-fling-20-$p.cg* | head -1); mkdir -p data/cache; python3 scripts/misses.py 5 $f > data/cache/$p.txt; python3 scripts/groups.py 5 $f >> data/cache/$p.txt; grep '^| all' data/cache/$p.txt | sed "s/| all/| $p/"; done
