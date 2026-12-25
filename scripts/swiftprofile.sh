#!/bin/bash
# swiftprofile.sh all|other : the Swift program with the weighed profile. When swift-frontend stops at a function, its record is dropped and the build goes on
export R=$HOME/r BASE=main; cd ~/v; set=$1; p=$R/profile-swift; T=/opt/swift/usr/bin/llvm-profdata; other="chat-fling-live sticker-grid-fling chat-stream-burst"; scenes=$other; [ $set = all ] && scenes+=" media-grid-fling media-grid-zoom search-typing"
f=$(for s in $scenes; do ls $p/$s-*.profraw; done); touch $p/dropped-$set
for turn in $(seq 40); do NAMES=$p/dropped-$set python3 -I scripts/weigh.py $p/$set.w $f && $T merge -o $p/$set.profdata $p/$set.w || exit 1
  echo "$(date -u +%H:%M:%S) turn $turn, dropped $(wc -l < $p/dropped-$set)"; scripts/swift.sh swift-$set -Xswiftc -profile-use=$p/$set.profdata > $R/log/swiftprofile-$set.last 2>&1 && { tail -n 2 $R/log/swiftprofile-$set.last; $T show --detailed-summary $p/$set.profdata | tail -9; exit 0; }
  n=$(grep -oE 'on SILFunction "@[^"]+' $R/log/swift-swift-$set.log | sed 's/.*"@//' | sort -u); [ -n "$n" ] || { echo "another error"; grep -m3 error: $R/log/swift-swift-$set.log; exit 1; }; echo "$n"; echo "$n" >> $p/dropped-$set; sort -u -o $p/dropped-$set $p/dropped-$set; done
