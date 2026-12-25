#!/bin/bash
# report.sh SUBJECT : results.md out of the parts ~/r/s*.md, newest first as listed in ~/r/order, then push
{ printf '# KEY pixels: the drawing threads in media-grid-zoom, newest first\n\nBase: check-mix-1 = cfdb4633 (zoom with boxes on main bed25979). Ubuntu 24.04 x86_64, 4 cores, Swift 6.2.3 from the Docker image swift:6.2.3-noble, Rust 1.100.0, lavapipe of Mesa %s.\n\n' "$(dpkg-query -W -f '${Version}' mesa-vulkan-drivers)"
for p in $(cat ~/r/order); do cat ~/r/$p.md; echo; done; } > ~/v/results.md; bash ~/kit/push.sh "$1"
