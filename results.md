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

## COST: instructions of the main thread
Release packages from Devkit/desktop/package.sh, callgrind 3.22, three runs each. Prelude from `make-prelude.py`: 1.22 MB, a core and 40 `//@family` parts. Five times `--tap modal --key escape` in one start.
Callgrind cuts its counts at every start of `Screen.compile`, so one interval holds the compile of a modal, drawing it, closing it and the next tap. Millions of instructions, runs 1 / 2 / 3:

| | BASE | COMMIT | |
|---|---|---|---|
| first modal | 123.33 / 123.38 / 123.38 | 20.65 / 20.64 / 20.63 | 6.0 times less |
| second | 113.93 / 113.96 / 113.95 | 14.62 / 14.61 / 11.19 | 7.8 to 10.2 times less |
| third | 113.89 / 113.94 / 113.90 | 14.59 / 13.16 / 11.16 | 7.8 to 10.2 times less |
| fourth | 113.89 / 113.91 / 113.89 | 11.68 / 11.18 / 11.17 | 9.8 to 10.2 times less |
| `Screen.compile` alone, first modal | 107.52 / 107.57 / 107.59 | 4.80 / 4.80 / 4.80 | 22 times less |
| `Screen.compile` alone, second to fifth | 104.12 to 104.14 | 1.39 to 1.40 | 75 times less |
| `Screen.compile` of the page itself | 123.05 / 123.04 / 123.43 | 123.27 / 123.06 / 123.17 | the same |

The interval of the fifth modal also holds the final picture and the exit, so only its compile is comparable.
Against the expectation: the first modal saves 103 M, as expected (116 to 14 is 102), with a total about 7 M higher on both sides. The later ones save more than the expected four times. How the expected numbers were counted is not known here, the interval or the prelude may differ.
The spread of the later COMMIT intervals (11.2 to 14.6) lies outside the compile, which is constant. The cause was not looked into.

## Not run
macOS and Windows. The complete suites on the merge with main (only FIRST was asked). No test failed, so nothing was repeated on BASE.
