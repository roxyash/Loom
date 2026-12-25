# keep: the scene of the old flight kept through a change of the columns, results, newest first

Machine: Ubuntu 24.04 x86_64, 4 cores, 15 GB. Swift 6.2.3 from the Docker image swift:6.2.3-noble (/usr exported to /opt/swift/usr, only its swift, clang, lld and llvm programs in PATH), Rust 1.100.0.

## 1a. The ten change frames of check-wheel-14 3c82bbc4 by part (16:55 UTC)
Commands: `KEEP=... count.sh fourteen:media-grid-zoom main:media-grid-zoom`, `count.sh probe:media-grid-zoom`, `table.py DIR STEP...`. Million user instructions of the main thread, callgrind. Every number is the inclusive cost of the functions named in table.py. The two indented blocks are parts of the line above them.

| media-grid-zoom | mean of 240 | p99 (third largest) | max | painted | moved |
|---|---|---|---|---|---|
| main bed25979 | 12.71 | 39.86 | 46.52 | 238 | 0 |
| check-wheel-14 3c82bbc4 | 4.20 | 39.41 | 46.76 | 14 | 224 |

| part | 2 | 26 | 50 | 74 | 98 | 122 | 146 | 170 | 194 | 218 |
|---|---|---|---|---|---|---|---|---|---|---|
| total | 24.66 | 39.47 | 46.51 | 25.36 | 17.79 | 32.85 | 37.64 | 20.26 | 32.28 | 46.99 |
| tick (state set) | 0.01 | 0.01 | 0.01 | 0.12 | 0.01 | 0.01 | 0.01 | 0.01 | 0.27 | 0.01 |
| layout, view tree | 9.32 | 12.11 | 4.83 | 6.67 | 4.48 | 9.32 | 5.63 | 4.15 | 8.88 | 11.58 |
|   followed update | 0.19 | 0.85 | 1.61 | 1.35 | 0.95 | 0.97 | 1.38 | 1.14 | 0.87 | 1.35 |
| painter | 13.66 | 25.92 | 31.24 | 17.03 | 12.14 | 21.41 | 27.14 | 13.51 | 15.66 | 28.14 |
|   shown, aim | 3.49 | 9.06 | 12.91 | 6.90 | 5.20 | 7.65 | 10.97 | 5.56 | 5.77 | 11.02 |
|   photo asked | 0.88 | 1.43 | 1.63 | 0.66 | 0.37 | 0.77 | 1.43 | 0.55 | 0.36 | 0.90 |
|   endsOutside | 0.15 | 0.73 | 1.40 | 0.68 | 0.36 | 0.57 | 1.20 | 0.56 | 0.36 | 0.91 |
|   carry notes | 0.27 | 0.32 | 0.23 | 0.24 | 0.21 | 0.33 | 0.23 | 0.19 | 0.24 | 0.33 |
| stage: Scene::paint | 1.09 | 0.56 | 8.63 | 0.40 | 0.15 | 0.44 | 2.70 | 1.43 | 5.93 | 4.73 |
|   atlas upload | 0.01 | 0.00 | 7.33 | 0.00 | 0.00 | 0.14 | 1.82 | 1.05 | 5.63 | 4.01 |
| renderer | 0.44 | 0.66 | 1.47 | 0.36 | 0.26 | 0.51 | 1.09 | 0.41 | 0.38 | 0.97 |

- The table comes from a build with a throwaway probe in it (scripts/probe.py), its totals are within 1 % of the plain build. The split by kind of tile did not work in this run (no tile was counted), it is being repeated. So nothing here says yet how much of the painting is for tiles whose photo stays.
- "atlas upload" are photos whose pixels are there and that the renderer's atlas sees for the first time. No way of painting saves that.
- "shown, aim" is the start of the motions with the look of each element in motion. check-wheel-21 has commits against it.

## 0. Both Release packages are built (16:36 UTC)
- check-wheel-14 3c82bbc4 and main bed25979, `scripts/prepare.sh COMMIT NAME`, side by side, 45 minutes. No fix needed. prepare.sh and mark.py are those of verify-carry, reap.py keeps the steps named in KEEP.
- No count and no picture yet.
- This is the second session of KEY change (started 15:48), KEY keep since STATE 18:55 of work-notes.
