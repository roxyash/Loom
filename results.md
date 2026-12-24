# flights-merged

Merge of `4ae6c25c` (flights-box) into upstream main `a1cb4de` (newest main at the start, two commits after `2ef072e4`: #2823 and the tab highlight of LiquidGlass). Local only, no conflicts. BASE is `a1cb4de`.

Machine: 4 cores, Ubuntu 24.04, Swift 6.2.3 from the image swift:6.2.3-noble, Rust from Devkit/gpui/rust-toolchain.toml.

## 1. Compile: passed

- Devkit/gpui, release, features capture, `--locked`, cdylib: passed. Thin LTO of package.sh was switched off to save time (`CARGO_PROFILE_RELEASE_LTO=false`).
- Root package with tests (`swift build --build-tests`, debug): passed.
- Devkit/desktop with tests (`swift build --build-tests`, debug): passed.
