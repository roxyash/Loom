# confetti

- COMMIT 93877cb4423389937a76b26928deb9f443b08653, BASE cc704e208abc818e22da51e5e2a6f23897337a8f
- Machine: 4 cores, 15 GB, Ubuntu 24.04, Swift 6.2.3 from the image swift:6.2.3-noble. perf has no instruction counter here, so COST uses callgrind.

## Merge with main

COMMIT merges into main 37b72af (which contains #2802, a7c1d19) without conflicts. Git merged Painter.swift and README.md by itself.

By reading: in `Painter.content` a Text with keyframe letters goes to `draw(letters, ...)` and leaves before `text(...)`, the only caller of `flies(...)`. The two do not draw in the same frame. Not run yet.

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

Running.

## COST

Not run yet.
