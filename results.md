# KEY ready: the finished pieces of #1384 on main b692297d, newest first

Ubuntu 24.04 x86_64, 4 cores, Swift 6.2.3 from the Docker image swift:6.2.3-noble (/usr copied to /opt/swift), Rust 1.100.0.

## State 16:25 UTC
- Package of main b692297d: building since 16:09. The Rust library is done, Swift is running.
- **main b692297d does not compile on Linux**: LayerHostSlot.swift of LoomUI uses LoomLayerHost.contentSlot, which the portable host does not have. 5985f907, the commit right after it in main, adds the one line. All build trees here get that line as a throwaway patch (tools/linux-build-5985f907.patch), the same on every side; the branches stay on b692297d without it.
- The mark patch did not apply to window.rs of b692297d any more: tools/mark-b69.patch does the same.
- Nothing is counted yet.

## 3. The repair: check-ready-again = 933e6c23
226f33dd cherry-picked onto b692297d without a conflict, one commit. Compiles. **AnimationTests: 125 run, 0 failures** (`scripts/suite.sh ~/r/suite-again again lib-plain LoomDesktopTests.AnimationTests`, debug build). Its counts are KEY base's; the branch verify-base does not exist yet.

## 2. Search: check-ready-search = a272c1f1
4bdce13a and f5e11a70 cherry-picked onto b692297d without a conflict. Before I read the new task I had ported e31b8079 to b692297d on my own: the two trees do not differ by one byte. Compiles. **RowReplayTests 41, TransitionTests 38, MatchedGeometryTests 24, RestingPaintTests 8 run, 0 failures.**
count-later.log of verify-search holds no numbers (its packages were not built), so all five scenes are to be counted here.

## 1. Boxes: check-ready-boxes = 33071011
Three commits: fd17ed0e, 79309a32, 33071011. Without f0481c48 there is no table that knows "seen once", and so no `learn` that 48c5fc8f calls. The change: `learn(known, image, opaque)` is taken out of is_opaque as a function of its own (it empties the table at 2048 entries and writes the answer), and a photo that finds no place in the atlas is written down as not opaque with it. The one line in the tests that showed each photo once before (`stays_opaque`) is gone. So a photo hides its box in the first frame in which it is shown.
- Rust library tests (`scripts/shards.sh`, 4 processes): 929 listed, 910 passed, 18 ignored, 1 failed under a load of 15: a_growing_photo_is_read_once_and_a_jump_reads_what_is_needed, "media job timed out", a limit of 2 s. Alone 25 of 25 passed. main is to be run too.
- Mutations (`scripts/mutate.py`), one guard out at a time: clip, photo area, picture area, opaque, thin box, the kept answer, all blocks, failed photo. Each one fails at least one test (logs/mutate.log).
