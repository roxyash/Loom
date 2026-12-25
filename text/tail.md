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
