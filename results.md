# flights

COMMIT 045cc31162f0711ef9674bcd68b4cb8571d89e5d, BASE be076d9a7add8dcbccb9f4f07a530237999a9aaf, Linux x86_64, Swift 6.2.3, Rust 1.100.0, debug tests.

The branch flights-box has moved to 4ae6c25c since the task was written. Everything below is COMMIT unless it says otherwise.

## Compile

| Part | Result |
|---|---|
| Rust host library, release, capture | no errors |
| Devkit/desktop with all tests, debug | no errors |
| Root package with all tests, debug | no errors |

Windows and macOS were not compiled.

## FIRST

Devkit/desktop, the 11 classes with Flight, Fill, Shader, Scene, Game or Row in the name, in 4 parallel processes: 168 run, 0 skipped, 2 failed.

- `FlightTests.testTheMotionOfALiftedTargetAsksForFramesUntilItEnds` fails every time, also alone twice. The test is new, BASE does not have it. First message, line 737: `("nil") is not equal to ("Optional(20.0)")`: the keyframes with `since: arrival.since` do not run.
  - Cause: `landing.since` lacks `clock.mediaOffset`. 4ae6c25c adds it in `Flights.swift`. With that change the test passes.
- `GameTests.testASpriteInAListKeepsPlaying` failed once with other builds running (`805 bytes` is not equal to `801 bytes`), then passed alone twice. It depends on how fast frames are drawn. Main changed the test for that reason in b78e099c. BASE fails in the same way under load, in 2 of 3 runs of FIRST (without the flight tests), and passes alone twice. BASE was linked with the Rust library of COMMIT.

Repaired tests, ten runs each, alone:

| Test | Passed |
|---|---|
| `testATargetInAGameFliesUnderItsCamera` | 10 of 10 |
| `testABodyOfASceneInTheAirIsNotSteppedTwice` | 10 of 10 |

## Devkit/desktop complete

3 parallel processes, the root package compiled at the same time.

| Commit | Run | Skipped | Failed |
|---|---|---|---|
| COMMIT 045cc311 | 2041 | 0 | 2, the same two as in FIRST |
| 4ae6c25c, the head of flights-box | 2041 | 0 | 0 |

4ae6c25c was not asked for. It was run because it holds the correction. Its tests alone with FlightTests: 54 run, 0 failed.

## Root package complete

COMMIT, 3 parallel processes: 7146 run, 2 skipped, 0 failed. Skipped: `CommandOutputFileTests.testDirectCompileRequiresOneOutputPathWhenOutputFlagIsPresent` and `CommandOutputFileTests.testOnlyValidModulesAreSkippedAndOnlyWhenRequested`.

## Merged with main

COMMIT merged locally with TelegramMessenger/Loom main 0532a6ce, no conflicts, not pushed. The Rust host library and Devkit/desktop with all tests compile without errors.

FIRST, 15 classes, 4 parallel processes: 176 run, 0 skipped, 1 failed: `testTheMotionOfALiftedTargetAsksForFramesUntilItEnds`, same messages as on COMMIT. `testASpriteInAListKeepsPlaying` passes there.

The same merged tree with 4ae6c25c instead of COMMIT: 176 run, 0 skipped, 0 failed.

Main moved on during the run. With main 765b784b COMMIT no longer merges: conflicts in `Devkit/desktop/Sources/LoomDesktop/Painter.swift` (end of `paint`) and `Screen.swift` (three places: properties, `due` of the next frame, the flight functions beside `showsGuarded`). The first main commit that conflicts is 6c25e3a. The first for 8cfae7b is 18e6a1b (motion of cards). The head of flights-box is now 8cfae7b, on main 6bff004, and conflicts with 765b784b in the same two files. No conflict was resolved here, so nothing was compiled or tested on 765b784b.

## gpui

COMMIT, `cargo test --locked --lib --features capture`, debug: 502 tests, 497 passed, 5 ignored, 0 failed.
