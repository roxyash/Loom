# flights-merged

Merge of `4ae6c25c` (flights-box) into upstream main `a1cb4de` (newest main at the start, two commits after `2ef072e4`: #2823 and the tab highlight of LiquidGlass). Local only, no conflicts. BASE is `a1cb4de`.

Machine: 4 cores, Ubuntu 24.04, Swift 6.2.3 from the image swift:6.2.3-noble, Rust from Devkit/gpui/rust-toolchain.toml.

## 1. Compile: passed

- Devkit/gpui, release, features capture, `--locked`, cdylib: passed. Thin LTO of package.sh was switched off to save time (`CARGO_PROFILE_RELEASE_LTO=false`).
- Root package with tests (`swift build --build-tests`, debug): passed.
- Devkit/desktop with tests (`swift build --build-tests`, debug): passed.

## 2. FIRST: passed

Devkit/desktop, the 24 test classes that exist on Linux and have Flight, Card, Image, Picture, Media, Scene or Row in their name: 234 run, 0 skipped, 0 failed. FlightTests: 54 of 54.
MediaControlsTests is not part of a Linux build.

## 3. Devkit/desktop, complete: passed

2078 run, 0 skipped, 0 failed (LoomDesktopTests 2067, WindowsClipboardTests 10, SurfaceLifecycleTests 1). Run in 8 parts by class, 4 at a time.
