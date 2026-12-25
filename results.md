# KEY thread, results on x86_64 (newest first)

Machine: Ubuntu 24.04 x86_64, 4 cores, Swift from the Docker image `swift:6.2.3-noble`, Rust 1.100.0.

## 1d. Finding: an uncovered window comes back empty after the painter ended (fixed on check-thread-1)

While the thread paints, main's own gpui scene holds nothing but the pointer style (`apart::paint` calls `scene.point`). When the thread ends (panic, error), the next new frame is painted by main again, but an Expose WITHOUT a new frame made `Pane::present` draw main's empty scene. Test `an_uncovered_window_shows_its_last_frame_after_the_painter_ended`: 0 red pixels for 480000 on 92c876b0's code. Fix 8cc6a644: `Pane::whole` asks gpui for a complete render (`force_render`) as long as a closed link is in LINKS, the paint that follows takes the link out. 17 of 17 tests of apart pass with it.
A second new test (8812556e) with a painter that panics: `wait` returns at once, `send` returns false, closing does not hang. It passed without a fix.

`check-thread-1` = 8cc6a644 = check-thread-0 plus these two commits. Everything measured below or above without another word is 92c876b0.

## 1c. Swift tests, LoomDesktop package

Debug build, all 3559 tests in 3 processes (`suite.sh`), host library of 92c876b0 (release, --features capture, with the mark). 13 failures in 2 tests, both in SceneCarryTests (testABarThatFadesDuringAZoomLooksLikeAPaintedOne, testAWheelDuringAZoomMovesTheKeptScene), only by the number of moved steps, no picture differs. They fail alone too. The base e45ad74f has the same 13 failures with the same numbers (compared line by line with logs/scenecarry-e45ad74f.txt of verify-whole). So the six commits bring no new failure. These tests have no X window, the thread does not run in them.

## 1b. Rust library tests

- `cargo test --lib --features capture`, debug, all 891 listed tests over 4 processes (`shards.sh`): 878 passed, 0 failed, 13 ignored (marked so in the source).
- The 15 tests of apart (8 in apart/tests.rs, 6 in slot.rs, 1 in host.rs): `testbin desktop::apart`, 10 of 10 runs on the quiet machine pass (0.25 s each). 40 more runs, 12 at a time on 4 cores: 40 of 40 pass. No test that fails now and then was found.
- No fix was needed, so `check-thread-1` has no commit from this step.

## 1a. The Rust library compiles

92c876b0 (`check-thread-0`) compiles as it is, no fix needed: `cargo test --locked --lib --features capture --no-run` in Devkit/gpui. The lock file is right as well (--locked). Warnings: logs/warnings.txt.
