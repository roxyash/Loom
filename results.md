# keep: the scene of the old flight kept through a change of the columns, results, newest first

Machine: Ubuntu 24.04 x86_64, 4 cores, 15 GB. Swift 6.2.3 from the Docker image swift:6.2.3-noble (/usr exported to /opt/swift/usr, only its swift, clang, lld and llvm programs in PATH), Rust 1.100.0.

## 1b. How many tiles keep their photo in a change: what idea D can save at best (17:05 UTC)
Command: `kept.py DIR STEP...` on the profiles of the plain build of 3c82bbc4. First number: calls, second: M instructions, inclusive. `hosted` is a photo asked for, `keepPhoto` is a tile that flies out of the window and so keeps the photo of the old size.

| calls, M | 2 | 26 | 50 | 74 | 98 | 122 | 146 | 170 | 194 | 218 |
|---|---|---|---|---|---|---|---|---|---|---|
| hosted | 98, 0.89 | 152, 1.43 | 196, 1.63 | 79, 0.67 | 43, 0.38 | 89, 0.77 | 144, 1.43 | 66, 0.54 | 44, 0.36 | 107, 0.90 |
| keepPhoto | 0, 0.00 | 0, 0.00 | 74, 0.02 | 42, 0.01 | 0, 0.00 | 1, 0.00 | 64, 0.01 | 26, 0.01 | 0, 0.00 | 1, 0.00 |
| endsOutside | 16, 0.15 | 80, 0.73 | 154, 1.40 | 68, 0.68 | 36, 0.36 | 57, 0.57 | 120, 1.20 | 56, 0.56 | 36, 0.36 | 91, 0.91 |
| shown | 182, 3.49 | 533, 9.06 | 767, 12.92 | 400, 6.90 | 320, 5.20 | 463, 7.66 | 610, 10.97 | 346, 5.57 | 356, 5.77 | 652, 11.01 |
| image_paint | 22, 0.03 | 38, 0.07 | 196, 0.31 | 53, 0.07 | 7, 0.01 | 13, 0.02 | 136, 0.19 | 54, 0.08 | 44, 0.06 | 107, 0.16 |

- **In a change to more columns no visible tile keeps its photo** (steps 2, 26, 98, 194: 0; 122 and 218: 1). In a change to fewer columns about half of them do: 74 of 196 in step 50, 42 of 79 in step 74, 64 of 144 in step 146, 26 of 66 in step 170.
- So idea D in its plain form (paint every tile whose photo changes) can take something out of 50, 74, 146 and 170 only. The three dearest steps are 50, 218 and 26. 218 and 26 stay as they are, so **p99 (step 26, 39.4) and the max do not move at all by it**.
- A wider form could: not the tile is painted again but only its picture element, the other parts of the tile (box, badge, symbol, text) are taken out of the old scene. That works for every tile that was there before, in all nine changes after the first. This is what is being tried now.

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
