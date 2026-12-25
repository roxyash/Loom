#!/bin/bash
# turns.sh OUT ROUNDS SCENES PACKAGE... : clock in turns, cores 2 and 3, the first package is the base and is played twice
export R=~/r NB=~/nat/Benchmarks/NativeBaseline; cd ~/v; . scripts/sides.sh; out=$1 rounds=$2 scenes=$3; shift 3
s=("base=$(loom $1)" "again=$(loom $1)"); shift; for p in "$@"; do s+=("$p=$(loom $p)"); done
python3 scripts/rounds.py cpu data/$out $scenes $rounds 2,3 "${s[@]}"
