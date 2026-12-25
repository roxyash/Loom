# KEY table: the 12 conditions against GTK 4.20

Newest first. **State: done, 25 December, 20:15 UTC.** `all-on` = ce84d264 with the second thread, `allw-on` = the same with the photo worker of the bench replaced (scripts/worker.patch, code of the bench, columns of its own), `all-off` = ce84d264 without the thread, `main` = 5985f907.

**With the thread on `all` meets 10 of 12 and `allw` 11 of 12.** Not met by `all`: media-grid-zoom, time of all threads, mean by 4.51 ms per step (1.14) and p99 by 8.31 ms (1.14). Not met by `allw`: only the zoom's mean, by 3.74 ms per step (1.11, in 0 of 8 rounds).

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
| search-typing | all threads, mean, ms | 7.90 | 6.89: **0.87** (0.39 to 0.88), 5 of 5 met | 6.93: **0.86** (0.41 to 0.89), 5 of 5 met | 7.03: **0.87** (0.42 to 0.90), 5 of 5 met | 7.17: **0.89** (0.42 to 0.94), 5 of 5 met |
| search-typing | all threads, p99, ms | 27.86 | 16.25: **0.59** (0.22 to 0.61), 5 of 5 met | 16.51: **0.59** (0.23 to 0.60), 5 of 5 met | 16.95: **0.59** (0.25 to 0.62), 5 of 5 met | 16.72: **0.60** (0.23 to 0.65), 5 of 5 met |
| search-typing | main thread, mean, ms | 1.55 | 1.01: **0.64** (0.59 to 0.66), 5 of 5 met | 1.00: **0.63** (0.62 to 0.67), 5 of 5 met | 1.77: **1.16** (1.07 to 1.18), 0 of 5 **NOT MET** | 1.96: **1.24** (1.18 to 1.31), 0 of 5 **NOT MET** |
| search-typing | peak memory, MB | 238.76 | 208.84: **0.87** (0.84 to 0.88), 5 of 5 met | 212.23: **0.89** (0.86 to 0.89), 5 of 5 met | 210.55: **0.88** (0.88 to 0.88), 5 of 5 met | 210.71: **0.88** (0.85 to 0.89), 5 of 5 met |

Met: all-on 10 of 12, allw-on 11 of 12, all-off 7 of 12, main 7 of 12. Rounds used: media-grid-zoom 8 of 8, media-grid-fling 8 of 15, search-typing 5 of 5.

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
- all-off: search-typing, main thread, mean, ms: +0.24 (ratio 1.156)
- main: search-typing, main thread, mean, ms: +0.37 (ratio 1.239)

Thread on = `env LOOM_APART=1 GPUI_RENDERER=cpu LOOM_APART_TICK=0`. Command: `scripts/clock.sh data/table SCENE 8 on wide off main gtk` (rounds.py in turns, cores 2 and 3, nothing else running). A round counts only if no play in it lost 1 % or more to the host. In the fling 7 of 15 rounds were left out by that rule. Over all 15 rounds the main thread of the fling is at 0.84 for `all-on` and `allw-on`, the worst round 0.95, so the rule does not decide it. The search is `scripts/clock.sh data/table search-typing 5 on wide off main gtk`; its smallest ratios of all threads (0.39 to 0.42, 0.22 to 0.25) are the first round, in which GTK alone was twice as dear (17.11 ms against 7.8 to 8.0 in the other four; the first play of the search by GTK, so probably its first shader builds, not checked), the median does not lean on it. Raw: data/table.

## 1b. The zoom by thread, ms per step, median of the 8 rounds
| thread | allw-on | GTK 4.20 | difference | all-on |
|---|---|---|---|---|
| driver, the pixels (llvmpipe) | 31.36 | 28.37 | +2.98 | 30.37 |
| driver, the queue of the window (WSI swapchain q) | 1.85 | 1.93 | -0.08 | 1.82 |
| driver, its thread named after the program or thread that made it | 0.87 (named loom-render) | 1.10 (named ld-linux-x86) | -0.23 | 0.84 |
| Loom's painting thread (loom-render) | 0.66 | none | +0.66 | 0.65 |
| photo worker | 0.59 | 0.75 | -0.16 | 2.51 |
| main | 0.59 | 0.66 | -0.07 | 0.59 |
| all threads (its own median, not the sum) | 35.91 | 32.88 | +3.03 | 36.75 |

The rows are medians of their own, so they do not add up exactly; the median of the differences of one round is +3.74.
The driver's pixel threads are the largest part of what is left. The new worker takes 1.92 ms off the photo worker. The pixel threads of `allw-on` against `all-on` differ by -1.13 to +2.24 ms from round to round (median near +0.5) with the same pictures, so I read that as noise, not as a cost of the worker.

## 1c. The fling, main thread by part, `allw-on` against GTK
`scripts/perf.sh media-grid-fling 3`, `scripts/split.py`, three runs each under perf. The machine was faster in this run than in the clock (allw-on 0.78 here, 1.20 there), so read the shares, the numbers of the condition are those of section 1. The condition is met already.

### media-grid-fling, allw-on: 3 runs, 0.766 ms per step from samples, 0.777 ms from the thread clock over all steps

| part | all | own | driver | malloc | copy | kernel |
|---|---|---|---|---|---|---|
| Swift paint | 0.332 | 0.318 | 0.000 | 0.006 | 0.008 | 0.000 |
| layout | 0.094 | 0.089 | 0.000 | 0.004 | 0.001 | 0.001 |
| stage: Rust calls of the painter | 0.067 | 0.063 | 0.000 | 0.002 | 0.000 | 0.001 |
| Swift, rest | 0.061 | 0.059 | 0.000 | 0.001 | 0.001 | 0.000 |
| tick | 0.054 | 0.051 | 0.000 | 0.001 | 0.000 | 0.003 |
| event loop and X11 | 0.048 | 0.025 | 0.000 | 0.000 | 0.000 | 0.022 |
| other | 0.041 | 0.004 | 0.000 | 0.002 | 0.017 | 0.019 |
| bench: pictures | 0.031 | 0.026 | 0.000 | 0.001 | 0.000 | 0.005 |
| Loom host in Rust | 0.023 | 0.022 | 0.000 | 0.001 | 0.001 | 0.000 |
| photos and glyphs into the atlas | 0.009 | 0.009 | 0.000 | 0.000 | 0.000 | 0.000 |
| frame meter | 0.005 | 0.000 | 0.001 | 0.000 | 0.000 | 0.004 |
| sum | 0.766 | 0.666 | 0.001 | 0.017 | 0.027 | 0.055 |

### media-grid-fling, gtk-4.20: 3 runs, 1.207 ms per step from samples, 1.265 ms from the thread clock over all steps

| part | all | own | driver | malloc | copy | kernel |
|---|---|---|---|---|---|---|
| GSK nodes to ops | 0.760 | 0.274 | 0.261 | 0.029 | 0.001 | 0.195 |
| scene of the program | 0.387 | 0.267 | 0.017 | 0.013 | 0.000 | 0.090 |
| frame meter | 0.052 | 0.007 | 0.014 | 0.001 | 0.000 | 0.030 |
| other | 0.006 | 0.003 | 0.000 | 0.001 | 0.000 | 0.002 |
| GTK widgets and clock | 0.002 | 0.002 | 0.000 | 0.000 | 0.000 | 0.000 |
| submit | 0.001 | 0.000 | 0.001 | 0.000 | 0.000 | 0.000 |
| acquire | 0.000 | 0.000 | 0.000 | 0.000 | 0.000 | 0.000 |
| sum | 1.207 | 0.553 | 0.294 | 0.044 | 0.001 | 0.316 |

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
