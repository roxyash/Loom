# panel3d

COMMIT 69a606c928a3cd487d7ab9855501cfae0601006a, BASE faedf9889ca7de8c75d719b16ac743867a4e989c, Linux x86_64, Swift 6.2.3, Rust 1.100.0.

## Compile

| Part | Result |
|---|---|
| Root package with all tests, debug | no errors |
| Rust host library, release, capture | no errors |
| Devkit/desktop with all tests, debug | no errors |
| gpui tests, debug | no errors |
| LoomDesktop, release, COMMIT and BASE | no errors |

Not compiled: Windows and macOS. That leaves out the Metal side of this commit: `Sources/Loom3D/Panels.swift` and `Tests/Loom3DTests/PanelLikenessTests.swift` are in no Linux target.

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
  On BASE it fails the same way: alone 2 of 3 runs, the class 1 of 2 runs. On COMMIT alone 3 of 5 runs, the class 0 of 1. So main fails too, now and then, and this commit is not the cause.

## PICTURES

Release builds, 900 x 600, scale 1, `--wait 0.5`. The documents are next to the pictures.

| Document | BASE | COMMIT |
|---|---|---|
| `panels.loom` | `before-panels.png`: floor, sphere, box, shadows. No panel. | `after-panels.png`: both panels are there and readable. Left: title, text, button, round corners cut by the clip. Right: turned by 35 degrees, lit, its right side hidden by the box. Both cast shadows. |
| `emitter.loom` | `before-emitter.png`: only the floor and the sprites. | `after-emitter.png`: the panel is there, yellow sprites pass in front of it, blue ones are hidden behind it. Sprites cover a few letters. |

`after-panels-clicked.png`: `--click 330,330` on the button changes "Pressed 2" to "Pressed 3".
Scenes without panels give the same PNG bytes on BASE and COMMIT with one `--wait`: a scene with meshes only (1 run each, scale 2) and `emitter-only.loom` (3 runs each).

## COST

perf has no instruction counter on this machine, so callgrind, main thread, each process on one core. Documents: `spin.loom` (lit floor, turning box, sphere) and `emitter-only.loom`, both without panels. Instructions of the whole run, millions:

| Scene | Round | BASE | COMMIT | Difference |
|---|---|---|---|---|
| spin, 45 steps | 2 | 2111.01 | 2110.92 | -0.00% |
| spin, 45 steps | 4 | 1904.58 | 1904.59 | +0.00% |
| spin, 45 steps | 5 | 2112.03 | 2112.08 | +0.00% |
| emitter-only, 5 steps | 1 | 1973.69 | 1988.46 | +0.75% |
| emitter-only, 5 steps | 2 | 1973.74 | 1988.68 | +0.76% |

- A scene with meshes only did not get slower.
- A scene with `Emitter3D` and no panel got slightly slower: `SceneDriver3D.draw` 1501.5 to 1516.3, +1.0%. `RasterSpriteBrush3D.blend` is called equally often (443667) but its call of the SIMD4 rounding conversion takes 742.6 instead of 712.6 instructions. That conversion moved into `RasterOverlay3D.mix`. No fix was tried.
- Rounds 1 and 3 of spin are left out. LoomDesktop lowers the frame rate of a scene that takes long to draw, so in round 3 the two sides drew different numbers of frames (COMMIT 20% fewer instructions in total). In round 1 another thread worked during the start of some runs (main thread, 45 steps: BASE 2160.67, COMMIT 2170.21, +0.44%).
