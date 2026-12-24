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
Skipped: the two CommandOutputFileTests, message "loomc is not built beside the test bundle". On Linux they look for loomc one folder above the one it is built in. With a link to the built loomc in that place both pass (2 run, 0 failed).

## Pictures of the opened modal (Release packages of BASE and COMMIT)
`LoomDesktop demo/cards.loom --prelude FILE --tap modal --wait 1 --shot`, three runs each, and the fifth modal of one start, one run each: all 8 files are byte for byte the same (sha256 596dd3954e83...). Seen: the dimmed page, over it the card "Notifications" with "For Anna", two switches, Chat 1 to 3, "More chats" and "Save".
Without `--wait 1` the files are not the same: 5 runs of COMMIT gave one file, 5 runs of BASE gave 4 different ones. BASE and COMMIT differ there in 236 pixels, two BASE runs in 6, all compared differences of BASE and COMMIT inside the pressed "Modal" button on the dimmed page. It is still springing back from the press, in real time, so the picture depends on how long opening takes.
