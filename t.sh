#!/bin/bash
# t.sh BIN LOGNAME TEST... : each argument is one process, run side by side
b=$1; n=$2; shift 2; mkdir -p ~/tl; cd $(dirname $b)/../../..
export VK_ICD_FILENAMES=$(ls /usr/share/vulkan/icd.d/lvp_icd*.json | head -1)
one() { local s=$(date +%s); timeout 550 $b "$2" > ~/tl/$1-$(echo "$2"|tr '/,' '__' | cut -c1-90).log 2>&1; echo "$2 rc $? $(( $(date +%s)-s )) s: $(grep -E '^\s*Executed' ~/tl/$1-$(echo "$2"|tr '/,' '__'| cut -c1-90).log | tail -1)"; }
for t in "$@"; do one $n "$t" & done; wait
