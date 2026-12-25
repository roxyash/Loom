# all: results, newest first

Machine: Ubuntu 24.04 x86_64, 4 cores, 15 GB. Swift 6.2.3 from the Docker image swift:6.2.3-noble (/usr copied to /opt/swift), Rust 1.100.0.

## State 16:58 UTC
Building since 16:58: Release package of main 5985f907, Rust tests of check-all-0. Joining check-thread-2 meanwhile.

## 1. check-all-0 = check-base-2 3486d6c4 + search + boxes (pushed, NOT compiled yet)
| commit | from | conflict |
|---|---|---|
| a206d61a search | 4bdce13a and f5e11a70 folded into one | Painter.swift, one place: at the start of a frame the zoom branch opens the kept scene (carry.begin, interrupt, join) right after the lines that the search replaces. Both kept: isMoving, leavesLast and the new skipsContainers come first, then the kept scene opens. A kept scene is not opened while a transition runs (carries asks transitions.isEmpty), so the search and the zoom do not work in the same frame (read, not tested) |
| 2928a67f boxes | check-ready-boxes 33071011, its three commits folded into one | none |
