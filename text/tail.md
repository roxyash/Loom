Thread on = `env LOOM_APART=1 GPUI_RENDERER=cpu LOOM_APART_TICK=0`. Command: `scripts/clock.sh data/table SCENE 8 on wide off main gtk` (rounds.py in turns, cores 2 and 3, nothing else running). A round counts only if no play in it lost 1 % or more to the host. In the fling 7 of 15 rounds were left out by that rule. Over all 15 rounds the main thread of the fling is at 0.84 for `all-on` and `allw-on`, the worst round 0.95, so the rule does not decide it. The search is `scripts/clock.sh data/table search-typing 5 on wide off main gtk`; its smallest ratios of all threads (0.39 to 0.42, 0.22 to 0.25) are one round in which GTK alone was twice as dear, the median does not lean on it. Raw: data/table.

## 1b. The zoom by thread, ms per step, median of the 8 rounds
| thread | allw-on | GTK 4.20 | difference | all-on |
|---|---|---|---|---|
| driver, the pixels (llvmpipe) | 31.36 | 28.37 | +2.98 | 30.37 |
| driver, the queue of the window (WSI swapchain q) | 1.85 | 1.93 | -0.08 | 1.82 |
| painting thread, its time started in the driver's library | 0.87 | 1.10 (named ld-linux-x86) | -0.23 | 0.84 |
| painting thread, Loom's own (loom-render) | 0.66 | none | +0.66 | 0.65 |
| photo worker | 0.59 | 0.75 | -0.16 | 2.51 |
| main | 0.59 | 0.66 | -0.07 | 0.59 |
| all threads (its own median, not the sum) | 35.91 | 32.88 | +3.03 | 36.75 |

The rows are medians of their own, so they do not add up exactly; the median of the differences of one round is +3.74.
What is left is the driver filling pixels. The new worker takes 1.92 ms off the photo worker, but the driver's pixel threads of `allw-on` measure 0.98 ms more than those of `all-on` although both draw the same pictures; why was not looked into.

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
