# whole: results, newest first

Machine: Ubuntu 24.04 x86_64, 4 cores, 15 GB. Swift 6.2.3 from the Docker image swift:6.2.3-noble (/usr copied to /opt/swift), Rust 1.100.0. Glibc 2.39.

## 1a. SceneCarryTests, debug, check-whole-1 fc50c106 (13:20 UTC)
Command: `LoomDesktopPackageTests.xctest LoomDesktopTests.SceneCarryTests/NAME`, each test in its own process, once so far.
- Pass: testACarriedZoomLooksLikeAPaintedOne, testAPhotoThatArrivesDuringAZoomIsShown.
- Fail: testAZoomInterruptedAtAnyMomentLooksLikeAPaintedOne (10 of 12 seeds), testAThemeOrASizeThatChangesDuringAZoomIsShown (4), testRowsAreReplayedBesideAFlight (1).
- All 15 failures are at line 121: too few steps were moved (0 to 8 where 10 to 25 are wanted). No picture comparison (line 120) failed. So the pictures are right, but the scene is painted again where it should be moved. Log: logs/scenecarry-1.txt. Cause: being searched.

## 1. Compile: does check-whole-0 compile? The sources yes, the tests no, one error
- check-whole-0 = 598f665a on main bed25979. The Rust library compiles (release, `--features capture`), all Swift modules compile in debug.
- The test target does not: SceneCarryTests.swift:38, "ambiguous use of 'loom_host_redraw()'" (candidates in CLoomHost and LoomDesktop). It is the third place of the error that check-carry-2 57f25abe fixed at two places; the photo commits brought it back. Log: logs/compile-check-whole-0.txt.
- Fix: check-whole-1 fc50c106, `RenderWindows.current.redraw()` there too. With it `swift build --build-tests -Xswiftc -gnone` is complete without an error.
- Fixes of other sessions: 57f25abe (check-carry-2) is already in check-whole-0. check-notes-1 and check-cheap-1 do not exist. verify-cheap reports no needed fix, verify-notes does not exist.
- Release: running when this was written.
