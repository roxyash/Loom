# KEY ready: the finished pieces of #1384 on main b692297d, newest first

Ubuntu 24.04 x86_64, 4 cores, Swift 6.2.3 from the Docker image swift:6.2.3-noble (/usr copied to /opt/swift), Rust 1.100.0.

## State 16:25 UTC
- Package of main b692297d: building since 16:09. The Rust library is done, Swift is running.
- **main b692297d does not compile on Linux**: LayerHostSlot.swift of LoomUI uses LoomLayerHost.contentSlot, which the portable host does not have. 5985f907, the commit right after it in main, adds the one line. All build trees here get that line as a throwaway patch (tools/linux-build-5985f907.patch), the same on every side; the branches stay on b692297d without it.
- The mark patch did not apply to window.rs of b692297d any more: tools/mark-b69.patch does the same.
- Four packages: main, boxes (program of main, library of the branch), search (program of the branch, library of main), all. Libraries are built by scripts/so.sh in one tree with the settings of package.sh (thin LTO), programs by package.sh in one tree. logs/packages.log has their checksums. The LoomDesktop suite ran with libraries of the same source without LTO.
- Pictures of all scenes are compared, see the table. The counts are running.

## Counts
The branches are on 5985f907 now, as READ-FIRST and ready.md ask: boxes 3bd4f18f, search 916937fa, again 08f72508, all 6e1c3227. Each tree is the measured one plus the one line of 5985f907, which every measured program had as a patch. So all numbers below hold for them.

media-grid-zoom so far, two plays each: main 13.127, boxes 12.842 (-2.17 %), search 13.122 (-0.03 %), all 12.706 (-3.20 %).

M user instructions of the main thread per step, all 240 steps (`scripts/counts.sh`, `tools/count.sh PKG:SCENE`, table by scripts/rows.py). Main b692297d.

| scene | main | search | all |
|---|---|---|---|
| search-typing | 9.816 (first value, main is played twice more) | 8.523 (-13.2 %) | 8.522 (-13.2 %) |
| chat-fling-live | 8.108, 8.110 | 8.109 (+0.00 %) | 8.101 (-0.10 %) |
| sticker-grid-fling | 8.225, 8.221 | 8.224 (+0.01 %) | 8.218 (-0.06 %) |

**894f50af and be5ba68b took nothing of the gain of search: 13 % are left, far over the limit of 3 %.** The other scenes are running.
The first two plays of main in search-typing lost their parts to a collector that a stopped count had left behind. One of the two came out complete (890 parts, 9.816), but it is not used until it is confirmed.

## Pictures
Steps of 240 whose picture is that of main b692297d, byte for byte (`scripts/pairs.sh`, it runs `tools/pair.sh SCENE - main main+ boxes search all`, wgpu on lavapipe):

| scene | main again | boxes | search | all |
|---|---|---|---|---|
| media-grid-zoom | 240 | 240 | 240 | 240 |
| media-grid-fling | 240 | 240 | 240 | 240 |
| chat-fling-live | 240 | 240 | 240 | 240 |
| sticker-grid-fling | 240 | 240 | 240 | 240 |
| search-typing | 240 | 240 | 240 | 240 |
| chat-stream-burst | 240 | 240 | 240 | 240 |
| media-grid-zoom at a scale of 1.25 (`GPUI_X11_SCALE_FACTOR=1.25`, 2250 x 1700 instead of 1800 x 1360) | 240 | 240 | not asked | 240 |

## 4. All together: check-ready-all = 4ab9f1eb
Boxes, search and the repair, six commits, no conflict. AnimationTests, RowReplayTests, TransitionTests, MatchedGeometryTests and RestingPaintTests pass with the library of boxes (logs/suite/suite-all.txt). The complete suite did not run on it, it ran on boxes here and on search in verify-search.

## 3. The repair: check-ready-again = 933e6c23
226f33dd cherry-picked onto b692297d without a conflict, one commit. Compiles. **AnimationTests: 125 run, 0 failures** (`scripts/suite.sh ~/r/suite-again again lib-plain LoomDesktopTests.AnimationTests`, debug build). Its counts are KEY base's; the branch verify-base does not exist yet.

## 2. Search: check-ready-search = a272c1f1
4bdce13a and f5e11a70 cherry-picked onto b692297d without a conflict. Before I read the new task I had ported e31b8079 to b692297d on my own: the two trees do not differ by one byte. Compiles. **RowReplayTests 41, TransitionTests 38, MatchedGeometryTests 24, RestingPaintTests 8 run, 0 failures.**
count-later.log of verify-search holds no numbers (its packages were not built), so all five scenes are to be counted here.

## 1. Boxes: check-ready-boxes = 33071011
Three commits: fd17ed0e, 79309a32, 33071011. Without f0481c48 there is no table that knows "seen once", and so no `learn` that 48c5fc8f calls. The change: `learn(known, image, opaque)` is taken out of is_opaque as a function of its own (it empties the table at 2048 entries and writes the answer), and a photo that finds no place in the atlas is written down as not opaque with it. The one line in the tests that showed each photo once before (`stays_opaque`) is gone. So a photo hides its box in the first frame in which it is shown.
- **Rust library tests** (`scripts/shards.sh`, 3 processes): 929 listed, **911 passed, 0 failed**, 18 ignored. A first round under a load of 15 had one failure, a_growing_photo_is_read_once_and_a_jump_reads_what_is_needed ("media job timed out", a limit of 2 s); alone it passed 25 of 25. On main the 347 tests of media and stage pass.
- **LoomDesktop suite** (`scripts/suite.sh`, Swift tests of main against the unmarked release library of the branch, every class in its own process): 313 classes, 3866 tests, 1 failure, HeldCursorTests.testASelectionDraggedOffItsTextKeepsTheTextPointer. It fails alone 3 of 3 times, and 3 of 3 with the library of main too.
- Mutations (`scripts/mutate.py`), one guard out at a time: clip, photo area, picture area, opaque, thin box, the kept answer, all blocks, failed photo. Each one fails at least one test (logs/mutate.log).
