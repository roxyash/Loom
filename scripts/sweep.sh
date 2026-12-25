# sweep.sh [ROUNDS] : check-clock-1 against the package it stands on, thread on, in turns
export R=~/r NB=~/nat/Benchmarks/NativeBaseline; cd ~/v; . scripts/sides.sh
on() { echo "env LOOM_APART=1 GPUI_RENDERER=cpu LOOM_APART_TICK=0 $R/pkg/$1/LoomDesktop"; }
for s in ${SCENES:-media-grid-fling media-grid-zoom}; do python3 scripts/rounds.py cpu data/sweep $s ${ROUNDS:-8} 2,3 "mix-on=$(on mix)" "mix-on-again=$(on mix)" "sweep-on=$(on sweep)" "$GTK420" || exit 1; done
