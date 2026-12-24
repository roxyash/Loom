# panel3d

COMMIT 69a606c928a3cd487d7ab9855501cfae0601006a, BASE faedf9889ca7de8c75d719b16ac743867a4e989c, Linux x86_64, Swift 6.2.3, Rust 1.100.0.

## Compile

| Part | Result |
|---|---|
| Root package with all tests, debug | no errors |
| Rust host library, release, capture | no errors |
| Devkit/desktop with all tests, debug | no errors |
| gpui tests, debug | no errors |

Windows and macOS were not compiled.

## FIRST

- Loom3DPortableTests: 212 run, 0 skipped, 1 failed.
  - `PanelRaster3DTests.testAPanelIsPartOfTheAsciiPictureWithItsOwnLook` fails every time, also alone twice. The test is new, BASE has no such test.
  - Cause: the test passes `try stage(nodes)` to `draw` and keeps no reference. `Node3D.element` is weak, so the panel element is gone when the test asks for `quads` and the list is empty. First message: `[[0, 0, 255, 255], [0, 255, 0, 255], [0, 0, 255, 255], [0, 0, 255, 255]] is not equal to [[0, 0, 255, 255], [0, 255, 0, 255], [255, 0, 0, 255], [128, 0, 127, 255]]`.
  - `test-fix.patch` keeps the runtime alive. With it all 16 tests of PanelRaster3DTests pass. The renderer needs no change for this.
- Devkit/desktop, classes with Panel, Scene, Emitter, Sprite, Ascii, Mirror or Fill in the name: 76 run, 0 skipped, 0 failed (10 classes).
- gpui, tests with panel, scene, sprite or blend in the name: 8 run, 0 failed.

## SUITES

- gpui complete: 502 listed, 497 passed, 5 ignored, 0 failed.
- Root package complete: 7223 run, 2 skipped, 1 failed. The failure is the PanelRaster3DTests test above.
- Devkit/desktop complete: 2029 run, 0 skipped, 1 failed: `GameTests.testASpriteInAListKeepsPlaying`, `GameTests.swift:75: ("805 bytes") is not equal to ("801 bytes")`. It fails alone too (twice), and passes when the GameTests class runs alone.
