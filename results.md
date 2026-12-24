# confetti

- COMMIT 93877cb4423389937a76b26928deb9f443b08653, BASE cc704e208abc818e22da51e5e2a6f23897337a8f
- Machine: 4 cores, 15 GB, Ubuntu 24.04, Swift 6.2.3 from the image swift:6.2.3-noble. perf has no instruction counter here, so COST uses callgrind.

## Merge with main

COMMIT merges into main 37b72af (which contains #2802, a7c1d19) without conflicts. Git merged Painter.swift and README.md by itself.

By reading: in `Painter.content` a Text with keyframe letters goes to `draw(letters, ...)` and leaves before `text(...)`, the only caller of `flies(...)`. The two do not draw in the same frame. Confirmed below.

## Compile

COMMIT, Linux debug: root package with all tests compiles, `libloom_gpui.so` (release, capture) builds. Devkit/desktop with all tests compiles.

## FIRST

- root, Loom2DPortableTests: 133 run, 0 skipped, 0 failed.
- Devkit/desktop, the 15 classes with Physics, Confetti, Letter, Scene, Game or Text in the name: 146 run, 0 skipped, 0 failed.

## SUITES

Split into parallel processes, every listed test once.

- Devkit/desktop, complete: 2020 run, 0 skipped, 0 failed.
- root, complete: 7182 run, 2 of them skipped, 0 failed. The 2 skipped are CommandOutputFileTests: on Linux they look for `loomc` one folder above the place where it is built. With a link to `loomc` there both pass (run again alone: 2 run, 0 skipped, 0 failed).

## Merge with main, tests

Local merge of COMMIT and main 37b72af, not pushed. Root and Devkit/desktop compile with their tests.

- root, Loom2DPortableTests: 136 run, 0 skipped, 0 failed.
- Devkit/desktop, the 19 classes of FIRST that main and COMMIT have together: 159 run, 0 skipped, 0 failed.
- Text with keyframes inside Physics, 3 tests of `checks/LetterKeyframesPhysicsCheckTests.swift` (only in the local tree): 3 run, 0 failed. A Text "WWW" with `.letters()` and keyframes that show "KEYS" gives the same picture, byte for byte, as a plain "KEYS", at rest (`keyframes-rest.png`) and three frames after a tap that calls p2d.jump (`keyframes-jump.png`). "WWW" is not visible under or beside it. Without keyframes the same jump throws the letters (`www-jump.png`).

Note, not a double drawing: p2d.jump still starts a flight while keyframes show their letters. The 3 bodies of "WWW" are simulated and stay invisible. `Painter.flight(of:)` does not look at keyframe letters. By reading, if the keyframes end during the flight, the letters of "WWW" appear in the air. That moment was not run.

## COST

Release packages of BASE and COMMIT from Devkit/desktop/package.sh. Callgrind under Xvfb, instructions of the main thread between two calls of Bench.tick, averaged over scripted frames 0 to 59. Three runs each, BASE and COMMIT in turns. Only the first 60 of the default 240 frames, because callgrind plays less than one frame a second here.

| Scene | BASE, M instructions per frame | COMMIT | Median run | Lowest of the 3 runs, frame by frame |
|---|---|---|---|---|
| everything-window | 28.717, 28.697, 28.718 | 28.695, 28.700, 28.717 | -0.06% | -0.001% |
| chat-fling-live | 13.947, 13.960, 13.955 | 13.935, 13.957, 13.948 | -0.05% | +0.003% |
| media-grid-fling | 6.618, 6.639, 6.600 | 6.610, 6.606, 6.566 | -0.18% | +0.012% |

The numbers stay the same: the differences are inside the spread between runs of one build (up to 0.7%). Raw numbers per frame are in `cost/`.

## Not run

- Frames 60 to 239 of the three scenes.
- The complete suites on the merge with main (only FIRST ran there).
- macOS and Windows.
