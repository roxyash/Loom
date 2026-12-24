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

## 4. Devkit/gpui, complete: passed

`cargo test --locked --features capture`: 504 passed, 0 failed, 5 ignored (they need a private X server, dbus-run-session or an audio device).

## 5. EXTRA: can a card that is closed lose the picture that is still flying?

No. Lines are those of the merged tree.

- #2819 closes only the pictures a screen opened from files: `Devkit/desktop/Sources/LoomDesktop/Images.swift:81`. `Store::leave` (`Devkit/gpui/src/desktop/media.rs:387`) counts the owners of a path and releases the last one.
- A flight doesn't use that picture. `FlightPicture.taken` (`Flights.swift:14`) creates its own one, and `loom_snapshot_end` pushes a copy of the drawn pixels into it (`Devkit/gpui/src/desktop/stage/soft.rs:1241`). The id is never in `Images.handles`.
- It is closed when its last holder is freed (`Flights.swift:10`): the flight record (`Sources/LoomCore/FlightRegistry.swift:8`), the parked picture (`Flights.swift:41`) or the stand-in over an image (`Flights.swift:56`).
- `Desktop.screen` hands the flights to the next screen before the closed card is freed (`Window.swift:10`).

Checked with `FlightPictureLifeTests.testAPictureInTheAirOutlivesTheCardItCameFrom` (on this branch): a card with a photo from a file launches, closes and is freed, its photo is given back, another screen opens two pictures. The flying picture keeps its id and all its pixels, and the flight lands. Passed.

### Found next to it: a late flight can close a picture of the next window

`FlightPicture.deinit` (`Flights.swift:10`) closes its id without looking at the session. #2819 added that check for `Images` (`Images.swift:81`). When the last window closes, or a capture ends, the store is reset (`surface.rs:60`) and ids start again. A flight that is freed after that closes whatever has its id now.

Failing test: `FlightPictureLifeTests.testAFlightFreedAfterItsWindowKeepsThePicturesOfTheNextWindow`:

    XCTAssertNotEqual failed: ("1") is equal to ("1") - the late flight closed the picture of the next window

Reach: it needs a screen that outlives its window or capture, in a process that opens another one. I did not find or try a way to get there in the normal app with one window. Main has the same unguarded close in `Scenes.swift:73` and `GamePictures.swift:38`, so it isn't new as a pattern, but the FlightPicture case is new in this branch.

Fix: `FlightPicture-session.patch` (2 lines). With it both tests and all 54 FlightTests pass. It is not in the totals above and not pushed to the branch.

## 6. Root package, complete: passed

7219 tests: 7217 passed, 2 skipped, 0 failed. Skipped by themselves: `CommandOutputFileTests.testDirectCompileRequiresOneOutputPathWhenOutputFlagIsPresent` and `testOnlyValidModulesAreSkippedAndOnlyWhenRequested`. Run in 16 parts by class, 4 at a time, by calling the test binary directly.

No suite had a failing test, so nothing was run on BASE. Not run: pictures, cost, macOS, Windows, Devkit/media (not asked for).
