# all: results, newest first

Machine: Ubuntu 24.04 x86_64, 4 cores, 15 GB. Swift 6.2.3 from the Docker image swift:6.2.3-noble (/usr copied to /opt/swift), Rust 1.100.0.

## TAKE THIS: `check-all-2` = ca0a8aec5fcd44ac77ac992a4ad4bb6bdb299e68
Zoom check-proof-2, search, boxes, second thread and fling check-fling-5, one commit each, on main 5985f907. Compiled. Pictures equal to main in the three scenes with the thread off, and equal to that with the thread on: 240 of 240 everywhere. Thread on: `LOOM_APART=1 GPUI_RENDERER=cpu LOOM_APART_TICK=0`. Built and measured is ce84d264, ca0a8aec adds one test and the switch it needs.

## Where this session stopped (nothing is running)
- **Proven for check-all-2:** it compiles; pictures equal to main in six scenes with the thread off, and in the three scenes of the issue with it on; Rust library tests 982 passed, 0 failed; LoomDesktop suite 3935, 0 failures; main thread instructions -72.7 % zoom, -50.2 % fling, -13.4 % search (thread on -83.4, -68.7, -55.3 %).
- **Not met:** chat-stream-burst +0.23 % (limit 0.1 %), one run each, not split by piece.
- **Open:** the 12 conditions against GTK (KEY clock), pictures of the other three scenes with the thread on, macOS, Windows, a real graphics card, the fault of main in section 5.
- **Next step:** KEY clock measures check-all-2 off and on against GTK 4.20.
- **Hashes:** check-all-0 2928a67f and check-all-1 991f3a6c (older zoom check-base-2, only Rust tests ran on them, on check-all-1 the last commit only for the two repaired tests), check-all-2-no-fling 55c73515 (type checked only), check-all-2 ca0a8aec.

## 11. Peak memory, ce84d264 against main 5985f907
`tools/times.sh SCENE 3 main all2 all2:LOOM_APART=1:GPUI_RENDERER=cpu:LOOM_APART_TICK=0`, peakMegabytes of the report as tools/arena reads it, with drawing, in turns, median of 3 [smallest to largest].
| scene | main | off | on |
|---|---|---|---|
| media-grid-zoom | 335.1 [334.8 to 346.6] | 337.0 [335.3 to 339.6] | 341.2 [339.8 to 342.9] |
| media-grid-fling | 283.8 [283.6 to 289.4] | 285.0 [284.8 to 285.4] | 285.3 [285.1 to 285.4] |
| search-typing | 210.5 [210.5 to 217.4] | 211.6 [211.5 to 211.7] | 210.0 [209.3 to 210.1] |

With the thread the zoom takes about 6 MB more than main in the median, KEY thread had 36 MB more against its own thread off on 92c876b0. The times of these runs are in logs/memory.txt, three rounds only, not meant as a result.

## 10. The three other scenes, ce84d264 with the thread off, and the counts with the thread on
`JOBS=3 tools/count.sh`, M per step, mean of 240, one run each (logs/count-second.txt); pictures as in section 6.
| scene | main | check-all-2 | | pictures equal to main |
|---|---|---|---|---|
| chat-fling-live | 8.108 | 8.091 | -0.2 % | 240 of 240 |
| sticker-grid-fling | 8.222 | 7.989 | -2.8 % | 240 of 240 |
| chat-stream-burst | 13.262 | 13.293 | **+0.23 %, above the limit of 0.1 %** | 240 of 240 |

The dearer chat-stream-burst: KEY fling had +0.11 % there for the fling alone (one run each), the rest was not split by piece. In sticker-grid-fling the second play of main has only 96 of 240 pictures like its first one, while check-all-2 has all 240: main's own scatter there, cause not looked for.

Main thread with the thread on (`LOOM_APART=1 GPUI_RENDERER=cpu LOOM_APART_TICK=0`), user instructions of the main thread only, the painter's work is not in it:
| scene | main | off | on | on against main |
|---|---|---|---|---|
| media-grid-zoom | 13.167 | 3.599 | 2.192 | -83.4 % |
| media-grid-fling | 5.078 | 2.528 | 1.588 | -68.7 % |
| search-typing | 9.816 | 8.500 | 4.390 | -55.3 % |
| p99 zoom, fling, search | 39.84, 9.94, 45.64 | 39.56, 8.52, 43.89 | 35.95, 7.06, 40.93 | |

These are instructions, not times. The times against GTK are KEY clock's.

## 9. The complete LoomDesktop suite on ca0a8aec
**3935 tests, 0 failures, 2 skipped.** `scripts/suite.sh ~/r/tree-t0/Devkit/desktop full 4`, debug build, 4 processes, host library of ce84d264 (release, capture, with the mark; the Rust sources of both commits are the same). These tests have no X window, the second thread does not run in them.

## 8. Pictures with the second thread on, ce84d264
`ONE=1 tools/window.sh SCENE all2 all2+ all2:LOOM_APART=1:GPUI_RENDERER=cpu:LOOM_APART_TICK=0:LOOM_APART_WAIT=1:LOOM_APART_STATS=1`, read from the X server, byte for byte (logs/window-*.txt).
| scene | off against off | on against off | jobs = presented |
|---|---|---|---|
| media-grid-zoom | 240 equal | **240 equal** | 304 |
| media-grid-fling | 240 equal | **240 equal** | 315 |
| search-typing | 240 equal | **240 equal** | 361 |

KEY thread saw 233 steps of the zoom one level off with 92c876b0. That is gone here (its later commit 6f0a8442, which tells the painter what main dropped, is in).

## 7. Counts, check-all-2 ce84d264 (thread off) against main 5985f907
`JOBS=3 tools/count.sh main:SCENE all2:SCENE ...`, LP_NO_RAST=1, M user instructions of the main thread, all 240 steps, one run each, no build beside it. Raw: cg/*/frames.json, logs/count-first.txt.
| scene | | mean | median | p95 | p99 | max |
|---|---|---|---|---|---|---|
| media-grid-zoom | main | 13.167 | 12.897 | 20.18 | 39.84 | 47.06 |
| | check-all-2 | **3.599, -72.7 %** | 2.224 | 6.65 | 39.56 | 45.53 |
| media-grid-fling | main | 5.078 | 4.114 | 8.90 | 9.94 | 13.37 |
| | check-all-2 | **2.528, -50.2 %** | 1.402 | 7.20 | 8.52 | 10.21 |
| search-typing | main | 9.816 | 7.499 | 29.82 | 45.64 | 51.78 |
| | check-all-2 | **8.500, -13.4 %** | 6.330 | 27.56 | 43.89 | 50.23 |

In the zoom 228 steps are moved (2.424 M), 10 painted (31.05 M), 2 idle. Its p99 is one of those ten painted steps, so it hardly falls. Single runs: other sessions saw main against itself up to 0.7 % apart in the fling, so the last digit of the media scenes is scatter.

## 6. Pictures, check-all-2 ce84d264 (thread off) against main 5985f907
`ONE=1 tools/pair.sh SCENE - main main+ all2`, all 240 steps, byte for byte, one program at a time on a quiet machine (scripts/measure.sh, logs/pair-*.txt).
| scene | main again | check-all-2 | steps of check-all-2 |
|---|---|---|---|
| media-grid-zoom | 240 of 240 | **240 of 240** | 229 moved, 10 painted, 1 idle (main 239 painted, 1 idle) |
| media-grid-fling | 240 of 240 | **240 of 240** | 240 painted |
| search-typing | 240 of 240 | **240 of 240** | 240 painted |

## 5. Swift tests of check-all-2 ce84d264, debug, each class or test in a process of its own (scripts/classes.sh)
`check-all-2` = ca0a8aec is ce84d264 plus one commit: a test of a wheel in a zoom and a zoom in a fling (each step to 54, against a window without bands and without a kept scene), and the switch `reusesBands` it needs. It passes. Everything measured is ce84d264.

58 processes: RowBandTests 12, RowReplayTests, TransitionTests 38, AnimationTests 125, MatchedGeometryTests 24, RestingPaintTests 8, PinnedHeaderTests 28, BlendReachTests 6 and every test of SceneCarryTests. All pass except the first form of that test, which compared with a window that reuses no row, see the next point. logs/swift/classes-all2.txt.

**A fault that is in main 5985f907 already, found by the new test: a zoom that starts while the list scrolls shows tiles at their old size.** 3 columns, a wheel in every step from step 1, a change to 5 columns at step 6: from step 9 on three tiles that the wheel brings in are drawn 146 wide in place of 93, up to 8000 pixels of 153600 with a difference of up to 219. Only when rows are reused (`reusesRows`, the way the app runs), against the same window that paints all rows. Main alone: probe/ProbeTests.swift, probe/main-9-*.png. check-all-2 with and without bands and with and without a kept scene shows the same picture as each other, so none of the pieces brings or changes it. Not repaired here: it is main's. Whether one of the bench scenes reaches it was not checked. What I read, not proved: a tile outside the window that is painted ends its motion there (cull), a row that is passed over (isAway) keeps it.

## 4. check-all-2 = check-proof-2 f6a1e743 + search + boxes + second thread + check-fling-5 a531f009, one commit each
Search, boxes and thread go onto the newest zoom without a conflict (`check-all-2-no-fling` = 55c73515, the same without the fling). The fling is five of its six commits, folded into one:
| place | how |
|---|---|
| 5a25c780, a quad under an opaque picture | left out, the boxes do the same and more. hidden.rs needs nothing of it |
| who decides, the kept scene or the band | **the kept scene asks first.** drawBand steps aside while a kept scene is open, painted in place, late or resumed (SceneCarry.isBusyWithScene). A band copies rows with cut clips by the last frame, a kept scene needs whole items with their own places. A band that stepped aside is not taken up again: it needs the number of the frame right before |
| media.rs, retire_idle | both: a picture that keeps all its variants is passed over first, then the comparison of the boxes |
| replay.rs, loom_host.h, stage.rs begin | both |
| window.rs, restage | carried frame or painted frame, then "is it the same", then the painter thread, and only when nobody took it the kept ground. With a thread there is no ground: main's own scene is not shown |
| Painter.swift, isAway | both: the note for the band and passOver for the kept scene |
| Painter.swift, frame start | the lines of the search, news and framePins, the kept scene |
| Frame::clear | also sets the number of a frame to 0, a moved frame has no stretch that is known |

Faults that only the sum has, or that were in a piece, repaired in that commit:
- A box at the end of the kept ground was hidden by the photo after it, and stayed hidden when that photo went. The next item is now only asked inside the painted stretch. Test in ground_tests.
- `mark` of the search in a page (FoundText.swift) forgot the rows but not the bands. Read, no test.
- Enlarged pictures are not swept in a frame over a kept ground (nothing marks them there). Read, no test.
New test for both together: testAWheelDuringAZoomAndAZoomDuringAFlingLookLikePaintedRows.

## 3. Rust library tests, `cargo test --lib --features capture`, 4 processes (scripts/shards.sh)
| | listed | passed | failed | ignored |
|---|---|---|---|---|
| check-all-0 2928a67f | 956 | 938 | 0 | 18 |
| check-all-1 a33b0c85 | 980 | 960 | 2 | 18 |
| check-all-2 ce84d264 | 1000 | 982 | 0 | 18 |

The two of check-all-1, both pass on 991f3a6c (run alone): apart::host every_method_of_every_system_is_handed_on asks cargo for its metadata offline and needs `cargo fetch` first, no fault of the code; a_step_is_sent_to_the_painter_with_the_turn_of_its_time was my new test, it went back in time in one window and so had two timers for each step. 991f3a6c differs from a33b0c85 only in that test.
**A fault of the plain merge, fixed in check-all-1**: with the thread on a spinner would have stood still, main (a166c34e) turns it without a new scene and the painter never heard of it. Without the fix the new test fails at step 1. check-mix-2 has no such spinner under it (bed25979), so it is not touched.

## 2. check-all-1 = check-all-0 + check-thread-2 = 991f3a6c (joined by hand, type checks)
Merge of 6f0a8442. In conflict: stage.rs, stage/carry.rs, stage/soft.rs, stage/soft/sprite.rs, surface.rs, window.rs.
| place | kept | why |
|---|---|---|
| stage.rs, Outline | main, with Arc and OnceLock | main keeps the steps of a path and builds the gpui path only when it is drawn (Contours, Rc and OnceCell). A scene has to cross threads, so Rc became Arc and OnceCell became OnceLock. With the thread on the path is therefore built on the painter |
| stage.rs, Scene | both | main's `time` (spinner colours) and the thread's `home` (where the buffers go back to) |
| stage.rs, eq, drop, begin, end | both | Arc::ptr_eq and into_inner of the thread, items_alike and Frame::clear of main (the thread cleared only items and stops, main also has colors and cycles) |
| stage.rs, paint | main's split in paint and paint_items, with painter::sweep and media::sweep_enlarged in paint only | paint_items also draws the still parts beside a spinner, there nothing may be swept |
| stage.rs, text | the thread | a text carries its block, `last_text` is gone |
| stage/carry.rs, carry/shapes.rs | the zoom, with Arc, `home`, `time` and the block | as in check-mix-2, plus `time` |
| soft.rs, sprite.rs | main's `zooms` and signature, the thread's Bitmap and block | |
| surface.rs, window.rs imports | main's list plus painter, apart | pinch moved in main |
| window.rs, paint | main's stills of a spinner, else apart::paint | |
| window.rs, turn_scene (no conflict shown) | new: a frame that only turns a spinner is sent to the painter when there is one | without it main would draw it into its own scene, which nobody shows while the thread paints. Test: a_step_is_sent_to_the_painter_with_the_turn_of_its_time |
Read, no change needed: the table of opaque pictures (boxes) is one per thread, the painter fills its own; is_under runs where the scene is painted.

## 1. check-all-0 = check-base-2 3486d6c4 + search + boxes = 2928a67f
| commit | from | conflict |
|---|---|---|
| a206d61a search | 4bdce13a and f5e11a70 folded into one | Painter.swift, one place: at the start of a frame the zoom branch opens the kept scene (carry.begin, interrupt, join) right after the lines that the search replaces. Both kept: isMoving, leavesLast and the new skipsContainers come first, then the kept scene opens. A kept scene is not opened while a transition runs (carries asks transitions.isEmpty), so the search and the zoom do not work in the same frame (read, not tested) |
| 2928a67f boxes | check-ready-boxes 33071011, its three commits folded into one | none |
