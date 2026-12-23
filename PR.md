# LoomDesktop: confetti and letters in Physics containers on Linux and Windows

## Key change

`p2d.burst`, `p2d.confetti` and `.letters()` work in LoomDesktop on Linux and Windows.

- The confetti rules move from `PhysicsPlugin.swift` to `Portable/Confetti2D.swift`, and `Letters2D.swift` moves to `Portable`. `LoomPhysicsPlugin` keeps its Metal layer and its letter layers behind small hooks.
- `LoomPhysicsHost` gets two requirements: `physicsColor(_:)` and `physicsLetters(_:)`.
- LoomDesktop paints a piece as a path (`Confetti.swift`) and a letter as a piece of the shaped text block (`LetterFlight.swift`), turned the way text along a path is.

## Reason

Both did nothing outside macOS, so the same screen celebrated on one platform only.

## Screenshot/video result

`before.png` is main at cf620b4d, `after.png` is this change at the same document and taps, `after-rest.png` is the same screen once everything is at rest. Headless LoomDesktop, `party.loom`. The resting picture has 0 pixels of difference to main after the same time. Pictures in the air differ a little from run to run, because a headless run follows the real clock.

## Testing

Tested commit: e32bfe41aa8703f4f01022aaabf97c97364010b4, on main 1f973cbb. Linux, Swift 6.2.3, Mesa software Vulkan.

- `swift test` in the root: 7101 tests in 4 parallel parts, 2 skipped, 0 failures (main at cf620b4d: 7077, 2 skipped, 0 failures)
- `swift test` in `Devkit/desktop`: 1907 tests, 0 failures (main at cf620b4d: 1891, 0 failures)
- New tests: 9 for confetti and 6 for letters in `Loom2DPortableTests`, 5 and 7 in `LoomDesktopTests`.
- `testExtrasStayViewsWithoutABodyOnAPortableHost` now runs 5 seconds instead of 2, because a burst there really flies.
- `scripts/unsafe-diff.sh` prints nothing.
- `Devkit/gpui` is not touched, so its Rust tests were not run.

Not tested:

- macOS. `Sources/Loom2D/PhysicsPlugin.swift` changed and was not compiled, because the change was made on Linux. `Loom2DTests` needs a run there.
- Windows, and a real window or GPU.
- The cost of a frame with thousands of pieces or hundreds of turned letters was not measured. Each piece is one path and each turned letter one small offscreen bitmap.

Known differences to LoomUI:

- A letter turns about the middle of its line box, and that box is its body. LoomUI uses the ink of the glyph.
- The letters of a text that is itself more than 60 points out of view are not painted.
- Open work on the 2D camera (branch desktop-game2d) touches the same hooks. Confetti is painted outside the camera transform, so whoever lands second has to put it under the camera as on macOS.

## Confirmation

- [x] No unsafe code, no comments in code, no new dependencies, no new element kinds.
- [ ] Compiled and tested on macOS and Windows.
