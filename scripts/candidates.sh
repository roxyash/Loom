export R=~/r NB=~/nat/Benchmarks/NativeBaseline; cd ~/v; . scripts/sides.sh
one() { python3 scripts/rounds.py cpu data/candidates $1 ${ROUNDS:-5} 2,3 "loom=$(loom main)" "loom-again=$(loom main)" "candidate=$(loom $2)" "$GTK420" || exit 1; }
one media-grid-fling fling; one media-grid-zoom zoom; one search-typing search
