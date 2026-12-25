#!/bin/bash
# guards-rust.sh OUT NUMBER... : Rust tests once per number with LOOM_GUARD=number; 101-106 hidden, 107-122 stage, 123-126 window, 127-132 media
OUT=$1; shift; mkdir -p $OUT; export OUT BIN=$(grep -oE "\(/root/r/target-guards[^)]*\)" ~/r/log/guards-rust-tests.log | tr -d '()' | tail -1); cd ~/r/guards/Devkit/gpui
one() { f=desktop::media; case $1 in 133|134|135|137) set -- $1; f="desktop::window desktop::stage::replay";; esac; [ $1 -lt 127 ] && f="desktop::window"; [ $1 -lt 123 ] && f="desktop::stage::replay desktop::stage::tests desktop::window::ground"; [ $1 -lt 107 ] && f=desktop::stage::hidden
  LOOM_GUARD=$1 timeout 900 $BIN $f --test-threads 2 > $OUT/$1.log 2>&1; rc=$?
  names=$(grep -oE "^test [a-z_:A-Z0-9]+ \.\.\. FAILED" $OUT/$1.log | awk '{print $2}' | sed 's/desktop:://' | sort -u | paste -sd' '); echo "$1 rc $rc $(grep -oE '[0-9]+ passed' $OUT/$1.log) ${names:-$([ $rc = 0 ] && echo NOBODY || echo CRASH)}"; }
export -f one; printf '%s\n' "$@" | xargs -P ${PAR:-2} -I{} bash -c 'one {}' | tee -a $OUT/table.txt
