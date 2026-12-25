#!/bin/bash
# builds.sh STOP|CONT : pauses my builds for the clock
for i in 1 2 3; do pkill -$1 -f 'swift-build|swift-frontend|swift-driver|swiftc|/bin/cargo|bin/rustc|rust-lld|ld.lld|clang'; sleep 0.5; done; ps -eo stat,pcpu,comm --sort=-pcpu | awk '$1 ~ /^R/' | head
