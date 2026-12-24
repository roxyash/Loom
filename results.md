# prelude: desktop-prelude-once

COMMIT 98a70fc919e14790a91528272aa1535b85c4c991, BASE 533d2fda (parent of COMMIT and merge base with TelegramMessenger/Loom main).
Linux x86_64, Ubuntu 24.04, 4 cores, Swift 6.2.3 (swift:6.2.3-noble), host library release with features `capture`.

## Compile (COMMIT)
Host library (Rust release) and Devkit/desktop with its tests (debug): built, no errors.

## FIRST (COMMIT)
60 run, 0 skipped, 0 failed: PreludeTests 5, CardTests 36, ChildScreenTests 19.
ScreensTests also matches the name, but is compiled only on Windows (`#if os(Windows)`), so it did not run here.

## Devkit/desktop complete (COMMIT)
2008 run, 0 skipped, 0 failed (all listed tests of the package, in two processes of 1004 each). The HostInput and LinuxPortal tests need the PlatformServices package, which is not in this repository, so they are not part of it here. The Windows only tests are not compiled on Linux.

## EXTRA: COMMIT merged into TelegramMessenger/Loom main 6c25e3a3 (local merge cdd7d2f5, not pushed)
The merge has no conflicts. Host library and Devkit/desktop with its tests: built, no errors.
FIRST again: 60 run, 0 skipped, 0 failed (PreludeTests 5, CardTests 36, ChildScreenTests 19).

## Root package complete (COMMIT)
7173 run, 2 skipped, 0 failed (all listed tests, in four processes).
Skipped: the two CommandOutputFileTests, message "loomc is not built beside the test bundle".
