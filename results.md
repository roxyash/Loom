# flights

COMMIT 045cc31162f0711ef9674bcd68b4cb8571d89e5d, BASE be076d9a7add8dcbccb9f4f07a530237999a9aaf, Linux x86_64, Swift 6.2.3, Rust 1.100.0, debug tests.

The branch flights-box has moved to 4ae6c25c since the task was written. Everything below is COMMIT unless it says otherwise.

## Compile

| Part | Result |
|---|---|
| Rust host library, release, capture | no errors |
| Devkit/desktop with all tests, debug | no errors |
| Root package with all tests, debug | running |

Windows and macOS were not compiled.

## FIRST

Devkit/desktop, the 11 classes with Flight, Fill, Shader, Scene, Game or Row in the name, in 4 parallel processes: 168 run, 0 skipped, 2 failed.

- `FlightTests.testTheMotionOfALiftedTargetAsksForFramesUntilItEnds` fails every time, also alone twice. The test is new, BASE does not have it. First message, line 737: `("nil") is not equal to ("Optional(20.0)")`: the keyframes with `since: arrival.since` do not run.
  - Likely cause, not run yet: `landing.since` lacks `clock.mediaOffset`. 4ae6c25c adds it in `Flights.swift`.
- `GameTests.testASpriteInAListKeepsPlaying` failed once with other builds running (`805 bytes` is not equal to `801 bytes`), then passed alone twice. It depends on how fast frames are drawn. Main changed the test for that reason in b78e099c. Not run on BASE yet.

Repaired tests, ten runs each, alone:

| Test | Passed |
|---|---|
| `testATargetInAGameFliesUnderItsCamera` | 10 of 10 |
| `testABodyOfASceneInTheAirIsNotSteppedTwice` | 10 of 10 |
