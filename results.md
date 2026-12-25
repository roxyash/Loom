# KEY ready: the finished pieces of #1384 on main b692297d, newest first

Ubuntu 24.04 x86_64, 4 cores, Swift 6.2.3 from the Docker image swift:6.2.3-noble (/usr copied to /opt/swift), Rust 1.100.0.

## Where this session stopped, 19:40 UTC: everything asked is done
| branch | commit on 5985f907 | what it brings on the main thread, pictures equal in all 240 steps | text |
|---|---|---|---|
| check-ready-boxes, 3 commits | 3bd4f18f | media-grid-zoom -2.2 %, media-grid-fling -3.6 %; all threads with a software driver -10.6 % and -10.9 % | text-boxes.md |
| check-ready-search, 2 commits | 7893d198 | search-typing -13.2 %, the other scenes at most +0.03 % | text-search.md |
| check-ready-again, 1 commit | 08f72508 | media-grid-zoom -1.0 % (verify-base, on 2700c9db) | text-again.md |
| check-ready-sweep, 1 commit | 20c56e73 | media-grid-fling -1.1 %, media-grid-zoom -0.35 % | text-sweep.md |
| check-ready-all, boxes + again + search | 0cfd0bff | media-grid-zoom -3.2 %, media-grid-fling -3.8 %, search-typing -13.2 %, no scene above main | for KEY clock |

**Found on the way**
- b692297d does not compile on Linux, 5985f907 repairs it with one line. All branches stand on 5985f907. The measured programs are b692297d plus that line, so the same source.
- The search branch as it was (f5e11a70) costs media-grid-fling 0.18 %, over the limit of 0.1 %. Repaired in 7893d198. **check-search-1 does not have this repair.**

**Open**
- The complete LoomDesktop suite ran on boxes (b692297d) and on search before the repair (verify-search, b4c0e82a), not on again, sweep or all. On search and all the test classes of the change ran after the repair, the guards were not taken out again: the new line only answers earlier for a row with an empty list.
- sweep and the third commit of boxes touch the same lines of media.rs, whichever comes second needs a small change. sweep is not in check-ready-all.
- HeldCursorTests.testASelectionDraggedOffItsTextKeepsTheTextPointer fails on main here too.
- All threads of check-ready-all were counted before the repair of search.
- Nowhere: macOS, Windows, a real graphics card, times.

Next step: KEY clock takes check-ready-all 0cfd0bff against GTK. No pull request was opened.

## Setup
- The mark patch did not apply to window.rs of b692297d: tools/mark-b69.patch does the same. tools/linux-build-5985f907.patch is the one line.
- Four packages at first: main, boxes (program of main, library of the branch), search (program of the branch, library of main), all; later search2, all2 (after the repair) and sweep. Libraries are built by scripts/so.sh in one tree with the settings of package.sh (thin LTO), programs by package.sh in one tree. The LoomDesktop suite ran with libraries of the same source without LTO.

## Counts
M user instructions of the main thread per step, mean of all 240 steps (`tools/count.sh PKG:SCENE`, tables by scripts/rows.py). Last state of every branch, plays in brackets:

| scene | main | search 7893d198 | all 0cfd0bff | sweep 20c56e73 |
|---|---|---|---|---|
| media-grid-zoom | 13.125 (3) | 13.103 (2), -0.17 % | 12.707 (2), **-3.19 %** | 13.079 (2), -0.35 % |
| media-grid-fling | 5.151 (6) | 5.153 (6), +0.03 % | 4.955 (3), **-3.81 %** | 5.093 (3), -1.14 % |
| search-typing | 9.816 (1) | 8.518 (1), **-13.2 %** | 8.518 (1), **-13.2 %** | not counted |
| chat-fling-live | 8.109 (2) | 8.106 (1), -0.03 % | 8.100 (1), -0.11 % | 8.104 (1), -0.06 % |
| sticker-grid-fling | 8.223 (2) | 8.221 (1), -0.02 % | 8.218 (1), -0.07 % | 8.213 (1), -0.12 % |
| chat-stream-burst | 13.264 (1) | not counted | 13.264 (1), +0.00 % | not counted |

The fling settled: the six plays of search are 5.115 to 5.171, those of main 5.142 to 5.166. The painter alone, which photos from the other thread do not touch: main 2.7908 (2.7890 to 2.7931), search before the repair 2.8002 (2.7991 to 2.8024), after it 2.7814 (2.7773 to 2.7838) (`scripts/painter.py`).

Below: the first form of search and all, before the repair, and boxes, which did not change.

The media scenes, three plays each (`scripts/rows.py`, p99 and max are means over the plays):

| scene | side | mean | of the plays | to main | median | p95 | p99 | max |
|---|---|---|---|---|---|---|---|---|
| media-grid-zoom | main | 13.125 | 13.129, 13.124, 13.123 | | 12.739 | 20.35 | 39.81 | 47.07 |
| | boxes | 12.841 | 12.844, 12.840, 12.838 | **-2.17 %** | 12.502 | 19.66 | 39.74 | 46.53 |
| | search | 13.123 | 13.114, 13.130, 13.125 | -0.02 % | 12.738 | 20.20 | 39.82 | 47.07 |
| | all | 12.706 | 12.709, 12.704, 12.705 | **-3.20 %** | 12.339 | 19.46 | 39.70 | 46.11 |
| media-grid-fling | main | 5.148 | 5.153, 5.148, 5.143 | | 4.292 | 8.64 | 9.97 | 13.38 |
| | boxes | 4.962 | 4.947, 4.983, 4.957 | **-3.61 %** | 4.137 | 8.44 | 9.82 | 13.17 |
| | search | 5.153 | 5.147, 5.153, 5.159 | +0.08 % | 4.293 | 8.61 | 9.78 | 13.40 |
| | all | 4.971 | 4.963, 4.971, 4.981 | **-3.44 %** | 4.131 | 8.55 | 10.15 | 13.18 |

chat-stream-burst, one play each: main 13.264, all 13.265 (+0.01 %).

**media-grid-fling, main against search, six plays each: the first form of the change costs 0.009 M per step (+0.18 %), over the limit of 0.1 %.** The means of the whole step hide it (main 5.142 to 5.166, search 5.147 to 5.183, +0.26 %), because photos come from another thread. The painter alone does not overlap: main 2.7890 to 2.7931, search 2.7991 to 2.8024 (`scripts/steps.py`, "painter" in frames.json). Cause (`scripts/funcs.py` on step 65): `isAway` asked `transitions.isEmpty` for every row out of sight, and each such question to another object goes through swift_beginAccess; main asked only for rows that hold something animated. Repaired in both branches: a row without anything animated is away without that question. check-ready-search is 7893d198 now, check-ready-all 0cfd0bff. Programs, pictures and counts of both were made again, see above.

M user instructions of the main thread per step, all 240 steps (`scripts/counts.sh`, `tools/count.sh PKG:SCENE`, table by scripts/rows.py). Main b692297d.

| scene | main | search | all |
|---|---|---|---|
| search-typing | 9.816 | 8.523 (-13.2 %) | 8.522 (-13.2 %) |
| chat-fling-live | 8.108, 8.110 | 8.109 (+0.00 %) | 8.101 (-0.10 %) |
| sticker-grid-fling | 8.225, 8.221 | 8.224 (+0.01 %) | 8.218 (-0.06 %) |

**894f50af and be5ba68b took nothing of the gain of search: 13 % are left, far over the limit of 3 %.**
The first two plays of main in search-typing lost their parts to a collector that a stopped count had left behind. One came out complete (890 parts, 9.816). verify-search has 9.817 to 8.524, -13.17 %, for the same change on b4c0e82a, so main was not played again.

## All threads together
callgrind over the whole run, all threads, lavapipe draws, `JOBS=3 tools/total.sh PKG:SCENE`, raw-total/. M user instructions of the whole run, with the start and the steps before and after the 240, one play each. `all` is the first form (4ab9f1eb), before the repair of search.

| scene | | all threads | to main | main thread |
|---|---|---|---|---|
| media-grid-zoom | main | 90189 | | 4645 |
| | boxes | 80656 | **-10.6 %** | 4552 (-2.0 %) |
| | all | 80854 | **-10.4 %** | 4520 (-2.7 %) |
| media-grid-fling | main | 41234 | | 2538 |
| | boxes | 36739 | **-10.9 %** | 2477 (-2.4 %) |
| | all | 36630 | **-11.2 %** | 2478 (-2.3 %) |

This is the work of a software driver. On a real graphics card the filled pixels are on the card.

## Peak memory
`scripts/memory.py 5 SCENE main boxes all2`: peakMegabytes of the bench report (VmHWM), as tools/arena takes it, without --frames, five plays, one play of every package side by side. MB, median (smallest to largest). all2 is check-ready-all 0cfd0bff.

| scene | main | boxes | all |
|---|---|---|---|
| media-grid-zoom | 329.0 (327.8 to 329.3) | 326.7 (324.4 to 327.5) | 327.6 (325.9 to 329.1) |
| media-grid-fling | 276.9 (276.7 to 277.4) | 277.0 (276.9 to 277.6) | 277.2 (276.4 to 277.6) |

Unchanged, all three overlap or nearly so.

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

The table is of the first form of search and all. Made again with the repaired ones (search 7893d198, all 0cfd0bff, logs/pair2-*.log): **240 of 240 in all six scenes for both**, and main against itself. check-ready-sweep 20c56e73: 240 of 240 in media-grid-zoom and media-grid-fling. The run at a scale of 1.25 was not made again.

## 4. All together: check-ready-all, first 4ab9f1eb, now 0cfd0bff
Boxes, search and the repair, six commits, no conflict. AnimationTests, RowReplayTests, TransitionTests, MatchedGeometryTests and RestingPaintTests pass with the library of boxes (logs/suite/suite-all.txt). The complete suite did not run on it.

## Sweep: check-ready-sweep = 20c56e73
6909aa97 of check-fling-5 alone on 5985f907, no conflict. Rust library tests: 928 listed, 910 passed, 0 failed, 18 ignored.

## 3. The repair: check-ready-again, first 933e6c23, now 08f72508
226f33dd cherry-picked onto b692297d without a conflict, one commit. Compiles. **AnimationTests: 125 run, 0 failures** (`scripts/suite.sh ~/r/suite-again again lib-plain LoomDesktopTests.AnimationTests`, debug build). Its counts are KEY base's (verify-base, section 1): media-grid-zoom -1.0 %, media-grid-fling unchanged, pictures equal.

## 2. Search: check-ready-search, first a272c1f1, now 7893d198
4bdce13a and f5e11a70 cherry-picked onto b692297d without a conflict. Before I read the new task I had ported e31b8079 to b692297d on my own: the two trees do not differ by one byte. Compiles. **RowReplayTests 41, TransitionTests 38, MatchedGeometryTests 24, RestingPaintTests 8 run, 0 failures.**
count-later.log of verify-search holds no numbers (its packages were not built), so all five scenes were counted here. After the repair of isAway the same four classes ran again on search and on all, with AnimationTests on all: 0 failures (logs/suite).

## 1. Boxes: check-ready-boxes, first 33071011, now 3bd4f18f
Three commits: fd17ed0e, 79309a32, 33071011. Without f0481c48 there is no table that knows "seen once", and so no `learn` that 48c5fc8f calls. The change: `learn(known, image, opaque)` is taken out of is_opaque as a function of its own (it empties the table at 2048 entries and writes the answer), and a photo that finds no place in the atlas is written down as not opaque with it. The one line in the tests that showed each photo once before (`stays_opaque`) is gone. So a photo hides its box in the first frame in which it is shown.
- **Rust library tests** (`scripts/shards.sh`, 3 processes): 929 listed, **911 passed, 0 failed**, 18 ignored. A first round under a load of 15 had one failure, a_growing_photo_is_read_once_and_a_jump_reads_what_is_needed ("media job timed out", a limit of 2 s); alone it passed 25 of 25. On main the 347 tests of media and stage pass.
- **LoomDesktop suite** (`scripts/suite.sh`, Swift tests of main against the unmarked release library of the branch, every class in its own process): 313 classes, 3866 tests, 1 failure, HeldCursorTests.testASelectionDraggedOffItsTextKeepsTheTextPointer. It fails alone 3 of 3 times, and 3 of 3 with the library of main too.
- Mutations (`scripts/mutate.py`), one guard out at a time: clip, photo area, picture area, opaque, thin box, the kept answer, all blocks, failed photo. Each one fails at least one test (logs/mutate.log).
