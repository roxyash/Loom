#!/bin/bash
# orders.sh : after variants.sh, the libraries with an ordering file (six scenes, the three the clock does not measure), and the profile with the text of never run functions kept apart
export R=$HOME/r BASE=main; cd ~/v; until grep -q " done$" $R/log/variants.out; do sleep 5; done; d=$HOME/v/data/order
for s in all other; do echo "$(date -u +%H:%M:%S) order $s"; LINK="-C link-arg=-Wl,--symbol-ordering-file=$d/libloom_gpui.so-$s.txt -C link-arg=-Wl,--no-warn-symbol-ordering" scripts/library.sh order-$s; done
echo "$(date -u +%H:%M:%S) use-prefix"; FLAGS="-Cprofile-use=$R/profile-rust/all.profdata" LINK="-C link-arg=-Wl,-z,keep-text-section-prefix" scripts/library.sh use-prefix; echo "$(date -u +%H:%M:%S) done"
