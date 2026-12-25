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
