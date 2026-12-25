# KEY table: the 12 conditions against GTK 4.20

Newest first. **State 20:08 UTC: fling and zoom measured, the search runs now.** `all-on` = ce84d264 with the second thread, `allw-on` = the same with the photo worker of the bench replaced (scripts/worker.patch, code of the bench, columns of its own), `all-off` = ce84d264 without the thread, `main` = 5985f907.

## 1. The table
Each cell: median of the rounds, then the ratio to GTK as median of the ratios of one round (least to greatest), and in how many rounds the condition is met. Met = median at or below 1.00.

| scene | condition | GTK 4.20 | all-on | allw-on | all-off | main |
|---|---|---|---|---|---|---|
| media-grid-zoom | all threads, mean, ms | 32.88 | 36.75: **1.14** (1.08 to 1.31), 0 of 8 **NOT MET** | 35.91: **1.11** (1.04 to 1.21), 0 of 8 **NOT MET** | 37.24: **1.15** (1.08 to 1.25), 0 of 8 **NOT MET** | 41.00: **1.25** (1.20 to 1.31), 0 of 8 **NOT MET** |
| media-grid-zoom | all threads, p99, ms | 56.83 | 64.27: **1.14** (1.10 to 1.22), 0 of 8 **NOT MET** | 52.68: **0.92** (0.87 to 0.97), 8 of 8 met | 64.49: **1.12** (1.00 to 1.22), 1 of 8 **NOT MET** | 68.22: **1.20** (1.06 to 1.26), 0 of 8 **NOT MET** |
| media-grid-zoom | main thread, mean, ms | 0.66 | 0.58: **0.92** (0.78 to 1.06), 7 of 8 met | 0.58: **0.91** (0.75 to 1.05), 7 of 8 met | 1.21: **1.91** (1.55 to 2.31), 0 of 8 **NOT MET** | 3.09: **4.61** (4.01 to 5.41), 0 of 8 **NOT MET** |
| media-grid-zoom | peak memory, MB | 380.81 | 342.55: **0.90** (0.90 to 0.92), 8 of 8 met | 343.39: **0.91** (0.90 to 0.92), 8 of 8 met | 337.13: **0.89** (0.87 to 0.91), 8 of 8 met | 336.58: **0.89** (0.88 to 0.91), 8 of 8 met |
| media-grid-fling | all threads, mean, ms | 84.44 | 26.37: **0.32** (0.29 to 0.35), 8 of 8 met | 25.86: **0.31** (0.27 to 0.34), 8 of 8 met | 27.02: **0.32** (0.29 to 0.35), 8 of 8 met | 28.33: **0.34** (0.31 to 0.37), 8 of 8 met |
| media-grid-fling | all threads, p99, ms | 285.39 | 70.04: **0.25** (0.24 to 0.29), 8 of 8 met | 63.51: **0.22** (0.21 to 0.29), 8 of 8 met | 73.81: **0.26** (0.24 to 0.29), 8 of 8 met | 75.30: **0.27** (0.26 to 0.30), 8 of 8 met |
| media-grid-fling | main thread, mean, ms | 1.42 | 1.17: **0.84** (0.71 to 0.95), 8 of 8 met | 1.20: **0.82** (0.68 to 0.92), 8 of 8 met | 2.17: **1.53** (1.32 to 1.71), 0 of 8 **NOT MET** | 2.82: **2.04** (1.78 to 2.28), 0 of 8 **NOT MET** |
| media-grid-fling | peak memory, MB | 369.25 | 285.76: **0.77** (0.77 to 0.78), 8 of 8 met | 288.12: **0.78** (0.78 to 0.78), 8 of 8 met | 285.95: **0.77** (0.77 to 0.78), 8 of 8 met | 285.40: **0.77** (0.76 to 0.77), 8 of 8 met |

Met: all-on 6 of 8, allw-on 7 of 8, all-off 4 of 8, main 4 of 8. Rounds used: media-grid-zoom 8 of 8, media-grid-fling 8 of 15.

Not met, median of the differences of one round:
- all-on: media-grid-zoom, all threads, mean, ms: +4.51 (ratio 1.138)
- allw-on: media-grid-zoom, all threads, mean, ms: +3.74 (ratio 1.114)
- all-off: media-grid-zoom, all threads, mean, ms: +4.90 (ratio 1.150)
- main: media-grid-zoom, all threads, mean, ms: +8.30 (ratio 1.253)
- all-on: media-grid-zoom, all threads, p99, ms: +8.31 (ratio 1.141)
- all-off: media-grid-zoom, all threads, p99, ms: +6.97 (ratio 1.124)
- main: media-grid-zoom, all threads, p99, ms: +11.51 (ratio 1.201)
- all-off: media-grid-zoom, main thread, mean, ms: +0.60 (ratio 1.908)
- main: media-grid-zoom, main thread, mean, ms: +2.37 (ratio 4.608)
- all-off: media-grid-fling, main thread, mean, ms: +0.75 (ratio 1.526)
- main: media-grid-fling, main thread, mean, ms: +1.41 (ratio 2.036)

Thread on = `env LOOM_APART=1 GPUI_RENDERER=cpu LOOM_APART_TICK=0`. Command: `scripts/clock.sh data/table SCENE 8 on wide off main gtk` (rounds.py in turns, cores 2 and 3, nothing else running). A round counts only if no play in it lost 1 % or more to the host. In the fling 7 of 15 rounds were left out by that rule. Raw: data/table.

## 2. Pictures
`scripts/pictures.sh SCENE main all allw` (tools/window.sh), media-grid-zoom and media-grid-fling, 240 steps each: `all` and `allw`, each with the thread off and on, **240 of 240 equal to main byte for byte in both scenes**, main against main too (logs/pic-*.log). With the thread on they were taken with LOOM_APART_WAIT=1, as KEY clock did, and the clock runs without it. The pictures of the search were not compared.

## 3. Packages
| name | commit | how |
|---|---|---|
| main | 5985f90707ef070957537444d1c074b5c867bd3f | scripts/build.sh |
| all | ce84d264bfec438dde8d9b879f6c1fc2f47350e9 | scripts/build.sh |
| allw | ce84d264 plus scripts/worker.patch | scripts/worker.py, scripts/allw.sh: the same two Rust libraries byte for byte (cmp), only the Swift program built again |
| GTK | program of origin/native-linux-final, GTK 4.20.1 of Ubuntu 25.10 | as in verify-clock, scripts/setup.md. It also needs `nlohmann-json3-dev` and `libvulkan-dev`, which setup.md does not say |

Machine: Ubuntu 24.04 x86_64, 4 cores, 15 GB, Swift 6.2.3 from the image swift:6.2.3-noble.
