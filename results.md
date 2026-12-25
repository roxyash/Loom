# apps: results, newest first

Machine: Ubuntu 24.04 x86_64, 4 cores, 16 GB. Swift 6.2.3 from the Docker image swift:6.2.3-noble (/usr copied to /opt/swift), Rust 1.100.0.

## a. Compile check-wheel-5 62e6fad5: yes, no fix needed
- Host library (release, feature capture), all Swift sources and all tests of Devkit/desktop (`swift build --build-tests -Xswiftc -gnone`, debug): no error.
- `cargo test --lib --features capture` in Devkit/gpui: running.

## c. SceneCarryTests on 3c5e2889 (the new tests, without the fixes), debug, each test in its own process, four side by side, once
Command: `scripts/carrytests.sh 3c5e2889 BUNDLE LIB SceneCarryTests 4`. The host library is that of c2f5b6a5, its Rust is the same. Logs: logs/scenecarry-3c5e2889. 27 tests: 16 pass, 11 fail.

**One picture differs: testAZoomInterruptedAtAnyMomentLooksLikeAPaintedOne, seed 1, after step 29.** The test stops at the first difference, so later seeds are not known.

**The three new tests pass without the fixes, so here they test nothing:**
- testAPictureThatWaitsOutsideTheWindowIsShownWhenItComesIn (all 7 contents pass; fix 6075cb7e)
- testATileThatLeavesAndIsInterruptedFliesFromItsPlace (all turns 6 to 16 with both wheels; fix 33dd5d58)
- testAWheelInTheMiddleOfAListShowsTheRowsItBuilds (all 4 cases; fix de1821fd)
No test of this class fails for bf840c88 or c7e27988 in a way that names them. 62e6fad5 has its own test in window.rs, not run on the old code here.

The other failures are too few moved steps, no picture differs: caret in another view 10/13, tap 2/4 twice, size 3/4, view comes 7/10, view goes 7/10, pressed beside a view 4/24, zoom in a view 3 to 5 10/13, beside other views 10/13, 0/13, 10/13, tap starts the zoom in a view 0/18, kept again after a tap 5/24, clock 11/12.

Cause of the failures of kind "photo" (`loom_image_show` is false, line 47): the test, not the product. `views(...)` calls prepareDesktopText, that is a capture, and the end of a capture empties the picture store (`media::reset`). `play` creates its photo before that. So the photo named "photo" was never shown in any test with a view, and every tile that has it waits for it during the whole flight.

## 2. SceneCarryTests on check-apps-1 1891e1c7 (= check-wheel-4 c2f5b6a5 + one line in the tests), debug, 14:00 UTC
Command: `scripts/carrytests.sh tree-test SceneCarryTests 3` (each of the 24 tests in its own process, three side by side, once so far).

**No picture differed in any test. 14 of 24 pass, 10 fail.** Two kinds of failure, both in the logs (logs/scenecarry-1):
- "too few": fewer moved steps than wanted.
- "photo": `XCTAssertTrue(loom_image_show(...))`, line 47, is false in tests with views. In these the photo named "photo" may never have been shown, so their equal pictures do not prove anything about photos yet.

Pass: testTheClockMovesOnInACarriedFrame, testATileWhoseCornersChangeWithoutPaintingThemIsCarried, testACarriedZoomLooksLikeAPaintedOne, testAWheelDuringAFlightBesideStandingRowsLooksLikeAPaintedOne, testAPhotoThatArrivesDuringAZoomIsShown, testAZoomInterruptedAtAnyMomentLooksLikeAPaintedOne, testAThemeOrASizeThatChangesDuringAZoomIsShown, testATapDuringAZoomIsShown, testAPointerThatHoversOverMovingTilesIsShown, testTilesThatLeaveAndComeBackDuringAZoomAreShown, testAVideoInATileKeepsPlayingDuringAZoom, testAFrameThatIsAskedForDuringAFlightDoesNotEndIt, testRowsAreReplayedBesideAFlight, testPhotosOfAViewThatArriveDuringAZoomAreShown.

| failing test | kind | moved / wanted |
|---|---|---|
| testAWheelDuringAZoomMovesTheKeptScene | too few, by 1 to 3 | 10/13, 17/18, 18/21, 26/29, 3/5, 9/10 |
| testABarThatFadesDuringAZoomLooksLikeAPaintedOne | too few | 1/107, 7/113, 11/117, 25/131, 34/141, 34/142 twice |
| testAZoomIsKeptAgainAfterATap | too few | 1/2, 1/8, 27/48, 41/60 |
| testACaretBlinksBesideAZoom | too few | 0/14, 18/46, 36/64, 56/84, 70/84, 70/108 twice |
| testAZoomThatStartsWithATapInAViewIsKept | too few | 0/4, 0/10, 0/20, 11/30 |
| testAZoomInAViewLooksLikeAPaintedOne | too few (3 to 5 only) and photo | 0/2, 2/7, 7/15, 16/24, 24/32, 25/33 |
| testACaretInAViewBlinksBesideAZoomInAnotherView | too few | 65/108 (124 steps, the zoom ends before) |
| testAZoomBesideOtherViewsLooksLikeAPaintedOne | too few and photo | second view alone: 0/4, 0/12, 0/29, 0/30; first: 3/4, 10/12, 27/29, 28/30; both: 3/4, 4/12, 20/29 |
| testAViewThatComesOrGoesDuringAZoomIsShown | too few and photo | hidden 0/1, 0/2, 4/6, 6/11, 6/12, 16/22, 24/30; removed 12/22, 12/30 |
| testAZoomBesideAViewThatCannotBeKeptIsPaintedUntilItCan | too few and photo | pressed 0/6, 0/16, 4/24 |

"moved" here is frames painted without the carry minus frames painted with it. Causes: being searched.

## 1. Compile: does check-wheel-4 compile? The sources yes, the tests no, one error at two places
- check-wheel-4 = c2f5b6a5 (contains check-wheel-3 = 3ebe28bb). The host library (`cargo rustc --release --locked --lib --crate-type cdylib --features capture`) and all Swift sources of Devkit/desktop compile, debug, without an error.
- The test target does not: SceneCarryTests.swift lines 245 and 262, `play(grid, ...)` gets a String where it now wants an Opening. Log: logs/compile-check-wheel-4.txt.
- Fix: check-apps-1, `play(alone(grid), ...)` at both places, no expectation changed. With it `swift build --build-tests -Xswiftc -gnone` is complete, no other error.
- 3ebe28bb alone was not built.
