# mix.sh [ROUNDS] : the table of the issue. mix = check-mix-3 (or -2), off = no switch, on = second thread. GPUI_RENDERER=cpu with LOOM_APART=1 is how KEY thread puts it on, the thread draws through wgpu itself
export R=~/r NB=~/nat/Benchmarks/NativeBaseline; cd ~/v; . scripts/sides.sh
on="env LOOM_APART=1 GPUI_RENDERER=cpu LOOM_APART_TICK=0 $R/pkg/mix/LoomDesktop"
one() { scene=$1; shift; python3 scripts/rounds.py cpu data/mix $scene ${ROUNDS:-5} 2,3 "main=$(loom main)" "off=$(loom mix)" "on=$on" "$@" "$GTK420" || exit 1; }
one media-grid-fling "fling=$(loom fling)"; one media-grid-zoom; one search-typing "search=$(loom search)"
