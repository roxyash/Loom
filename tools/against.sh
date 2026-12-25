#!/bin/bash
# against.sh SCENE TICKS RUN... : pair.sh for new runs against pictures of main that a pair.sh run of today left in $R/shots/SCENE
scene=$1; ticks=$2; shift 2; : "${R:=$HOME/r}"; export R; T=$(cd "$(dirname "$0")" && pwd); keep=$(mktemp -d)
[ -s "$R/shots/$scene/main.sums" ] || { echo "no pictures of main for $scene"; exit 1; }
"$T/pair.sh" "$scene" "$ticks" "$@" | grep "run "
python3 -I "$T/clean-pair.py" "$R/shots/$scene" "$ticks" main $(for run in "$@"; do echo "$run" | tr ':=,' '-__'; done) | grep -v "^  kinds"
