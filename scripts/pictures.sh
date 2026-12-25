#!/bin/bash
# pictures.sh SCENE FIRST PKG... : window.sh, every PKG with the thread off and on against FIRST and FIRST again
s=$1 f=$2; shift 2; ON=LOOM_APART=1:GPUI_RENDERER=cpu:LOOM_APART_WAIT=1:LOOM_APART_STATS=1; runs=($f $f+); for p in "$@"; do [ $p = $f ] || runs+=($p); runs+=($p:$ON); done
ONE=${ONE:-} bash ~/kit/tools/window.sh $s "${runs[@]}"
