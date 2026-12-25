#!/bin/bash
# suite.sh PACKAGE_DIR NAME SHARDS : the complete suite of a debug build, SHARDS processes side by side
cd $1; b=$PWD/.build/debug/$(ls .build/debug | grep 'PackageTests.xctest$'); export VK_ICD_FILENAMES=$(ls /usr/share/vulkan/icd.d/lvp_icd*.json | head -1)
mkdir -p ~/suite; $b --list-tests > ~/suite/$2.list 2>/dev/null; python3 ~/shards.py ~/suite/$2.list $3 ~/suite/$2.shard
for i in $(seq 0 $(($3-1))); do (s=$(date +%s); timeout 3000 $b "$(cat ~/suite/$2.shard.$i)" > ~/suite/$2.$i.log 2>&1; echo "shard $i rc $? $(( $(date +%s)-s )) s $(grep -E '^\s*Executed' ~/suite/$2.$i.log | tail -1)") & done; wait
grep -hE ' error: ' ~/suite/$2.[0-9].log | sed 's/.* error: //' | cut -c1-220 | sort | uniq -c
