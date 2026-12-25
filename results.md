# change: the ten frames in which media-grid-zoom changes its columns, newest first

Machine: Ubuntu 24.04 x86_64, 4 cores, 15 GB. Swift 6.2.3 from the Docker image swift:6.2.3-noble (/usr copied to /opt/swift), Rust 1.100.0, valgrind 3.22.0.

## 0. Build
- check-wheel-6 3dedac93 (package `six`) and main bed25979 (package `main`) build as Release packages without an error and without a fix. Both carry the throwaway mark and picture tool of tools/prepare.sh, LOOM_HOST_AVX2=0, symbols kept.
- `scripts/both.sh NAME` builds the Rust library and the Swift part side by side. Times: library 388 s, Swift 1596 s for `six`.
- No counts, no pictures yet.
