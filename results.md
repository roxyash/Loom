# base: results, newest first

Machine: Ubuntu 24.04 x86_64, 4 cores, 15 GB. Swift 6.2.3 from the Docker image swift:6.2.3-noble (/usr copied to /opt/swift, swift.org is blocked here), Rust 1.100.0.

## State 18:37 UTC (clock of this machine): the numbers
| | main 5985f907 | check-base-2 3486d6c4 | check-base-3 a45148bb |
|---|---|---|---|
| media-grid-zoom, mean, M per step | 13.16 | 4.12 (-69 %) | **3.90 (-70 %)** |
| 10 change frames | 31.40 | 32.69 (+4.1 %) | **31.25 (-0.5 %)** |
| p99 / max | 39.8 / 47.1 | 41.2 / 48.4 | **39.6 / 46.0** |
| moved steps | 0 | 226 | 228 |
| pictures equal to main | 240 | 240 of 240 | 240 of 240 |

**The goal "change frames not above main" is met by check-base-3 in the mean, not by check-base-2.** Of the ten frames 2, 98 and 122 stay above main (25.1 / 24.5, 15.8 / 15.6, 30.9 / 30.8). **Not met: "at most 0.1 % above main" in search-typing (+0.16 %) and sticker-grid-fling (+0.22 %)**, both with a scatter of main of 0.01 %. chat-fling-live (0.00 %) and chat-stream-burst (+0.03 %) are inside it. media-grid-fling is 0.04 and 0.46 % above main in two runs, main against itself 0.05 %.

Open, not done here: the +0.16 % of search-typing and the +0.22 % of sticker-grid-fling were not split by function; the one test with 3 moved steps for 4; the guards for LoomScreenFrames, tiled text, emoji and layers in place have no test of their own; check-wheel-28 to 31 are not taken over; main has more commits after 5985f907. Not measured: times, memory, other threads.

## 5. check-base-3 a45148bb = check-base-2 and check-wheel-27 ec5dc487 (main 5985f907)
- Conflicts: Animations.swift, Painter.swift, stage.rs. Kept: the look on the heap and in place of the branch (`Moving(look, onlyMoves:)`, `var out`), but **`first` stays a KeptLook as in 226f33dd**, the branch still has it as an optional of the large struct, which is what 226f33dd repairs; `lands` of main; the short way without the guards for path and svg, as on main; `zooms` false outside a painted frame as main and 33504e56 have it, the own rule of this port is gone; the branch's version of `contentEndsOutside`; `drawAtRest` of main with `paintKept` in it.
- Compiles, library and all tests, debug, no fix needed.
- AnimationTests, RestingPaintTests, BlendReachTests and all SceneCarryTests, each in a process of its own: 50 processes, 49 without a failure, **no picture differs.** One fails, only by the number of moved steps: testRowsThatAWheelBuildsDuringAZoomAreShownWhenALaterStepBringsThemIn, the case with blur(40) moves 3 steps, 4 are wanted. It is one frame at the start, the row guards of this port are not it (without `awaitsChange` also 3); not looked for further.
- `cargo test --lib --features capture`: 935 passed, 0 failed, 18 ignored.
- **Complete LoomDesktop suite: 3913 run, 3 skipped, 12 tests failed, all in SceneCarryTests, all only by the number of moved steps, no picture differs.** (`suite.sh ... port3 2`, two processes.) One is the test above. The other eleven all have a zoom in or beside a LoomView and move 0 steps, **and each of them passes in a process of its own**. So a test before them in the same process leaves something behind. The suite of check-base-2 ran in three parts, other classes came before, and had no failure. **Found: ModalShotTests and OpeningPressStageTests, both of main, only together.** They leave a motion of a native layer running, ModalShotTests with a clock 100 s ahead. DesktopStage asks for a redraw in every frame while any motion runs, and in the clock of these tests, which begins at 0, that motion never ends, so every frame is painted. The pictures are right, it is only the tests; an app has one clock. The commit after a45148bb ends such motions before a run, with it the two classes together no longer disturb. **The complete suite in the same two parts again, on ae7a6ad3: 3913 run, 3 skipped, 1 failed**, the one with 3 moved steps for 4 above, no picture differs (logs/suite-port4.txt). (The first push of this section said 0 failed, that was wrong.)

- **Pictures, main 5985f907 against check-base-3: media-grid-zoom 240 of 240 equal, byte for byte, 229 steps moved, only the ten changes painted. media-grid-fling 240 of 240 equal.** Release package of a45148bb; ae7a6ad3 after it changes only a test.
- **Pictures of the other four scenes, main 5985f907 against check-base-3:** search-typing and chat-stream-burst 240 of 240 equal. sticker-grid-fling one step apart, 239 of 239 equal shifted by one step (unshifted 96). chat-fling-live has two series of pictures on main itself (109 of 240 equal between two runs of main, the same number as in verify-cheap section 5): check-base-3 is equal to the run of main from 17:50 in 240 of 240 and to the one from 18:38 in 109 of 240 (logs/chat-fling-live-*.sums).
- Counts, nothing else running, media-grid-zoom and media-grid-fling:

| | mean of 240 | 10 change frames | p99 (third largest) | max | moved | change frames 2, 26 ... 218 |
|---|---|---|---|---|---|---|
| newmain-media-grid-zoom, run 1 | 13.163 (+0.00 %) | 31.397 (+0.00 %) | 39.81 | 47.14 | 0 | 24.5 39.8 47.1 24.6 15.6 30.8 37.7 19.4 29.2 45.1 |
| newmain-media-grid-zoom, run 2 | 13.160 (-0.02 %) | 31.397 (+0.00 %) | 39.82 | 47.06 | 0 | 24.6 39.8 47.1 24.6 15.6 30.8 37.7 19.5 29.2 45.1 |
| base2-media-grid-zoom, run 1 | 4.140 (-68.55 %) | 32.703 (+4.16 %) | 41.22 | 48.46 | 226 | 25.6 41.2 48.5 25.7 16.7 32.3 39.5 20.4 30.3 46.8 |
| base3-media-grid-zoom, run 1 | 3.898 (-70.39 %) | 31.240 (-0.50 %) | 39.59 | 46.04 | 228 | 25.1 39.6 46.0 24.3 15.8 30.9 37.2 19.4 29.2 44.9 |
| base3-media-grid-zoom, run 2 | 3.893 (-70.43 %) | 31.267 (-0.41 %) | 39.58 | 46.05 | 228 | 25.1 39.6 46.0 24.5 15.8 30.9 37.2 19.4 29.2 44.9 |
| newmain-media-grid-fling, run 1 | 5.079 (+0.00 %) | 5.192 (+0.00 %) | 9.99 | 13.38 | 0 | 6.4 3.9 8.6 4.0 8.7 4.2 4.1 4.0 3.9 4.2 |
| newmain-media-grid-fling, run 2 | 5.076 (-0.05 %) | 5.188 (-0.07 %) | 10.36 | 13.37 | 0 | 6.4 3.9 8.5 4.0 8.7 4.2 4.1 4.0 3.9 4.2 |
| base2-media-grid-fling, run 1 | 5.078 (-0.01 %) | 5.107 (-1.64 %) | 10.64 | 13.46 | 0 | 5.6 3.8 8.6 4.0 8.7 4.2 4.1 4.0 3.9 4.2 |
| base3-media-grid-fling, run 1 | 5.081 (+0.04 %) | 5.192 (-0.00 %) | 9.96 | 13.45 | 0 | 6.4 3.9 8.6 4.0 8.8 4.2 4.1 4.0 3.9 4.2 |
| base3-media-grid-fling, run 2 | 5.102 (+0.46 %) | 5.227 (+0.67 %) | 10.55 | 13.45 | 0 | 6.4 3.9 8.6 4.0 9.1 4.2 4.1 4.0 3.9 4.2 |

  The other four scenes, one run each, main twice:

| | mean of 240 | p99 | max |
|---|---|---|---|
| newmain-search-typing, run 1 | 9.817 (+0.00 %) | 45.63 | 51.79 |
| newmain-search-typing, run 2 | 9.816 (-0.01 %) | 45.63 | 51.78 |
| base2-search-typing, run 1 | 9.832 (+0.16 %) | 45.63 | 51.81 |
| base3-search-typing, run 1 | 9.832 (+0.16 %) | 45.63 | 51.78 |
| newmain-sticker-grid-fling, run 1 | 8.224 (+0.00 %) | 17.83 | 18.28 |
| newmain-sticker-grid-fling, run 2 | 8.225 (+0.01 %) | 17.82 | 18.28 |
| base2-sticker-grid-fling, run 1 | 8.244 (+0.25 %) | 17.88 | 18.31 |
| base3-sticker-grid-fling, run 1 | 8.242 (+0.22 %) | 17.88 | 18.29 |
| newmain-chat-fling-live, run 1 | 8.108 (+0.00 %) | 28.84 | 136.51 |
| newmain-chat-fling-live, run 2 | 8.108 (+0.00 %) | 28.85 | 136.53 |
| base2-chat-fling-live, run 1 | 8.121 (+0.17 %) | 28.93 | 136.54 |
| base3-chat-fling-live, run 1 | 8.108 (+0.00 %) | 28.83 | 136.48 |
| newmain-chat-stream-burst, run 1 | 13.264 (+0.00 %) | 24.74 | 128.99 |
| newmain-chat-stream-burst, run 2 | 13.264 (-0.00 %) | 24.74 | 128.95 |
| base2-chat-stream-burst, run 1 | 13.273 (+0.07 %) | 24.75 | 129.01 |
| base3-chat-stream-burst, run 1 | 13.268 (+0.03 %) | 24.75 | 128.95 |

## 4. check-base-2 3486d6c4 = check-base-1, check-wheel-20 dc387e29 and main 5985f907
- **main b692297d does not build on Linux**: LayerHostSlot.swift sets `contentSlot`, which the portable LoomLayerHost does not have. The next commit, 5985f907, is one line and repairs it. So the base is 5985f907, not b692297d.
- **A fault of the zoom branch, found by the new test testRowsWithATransitionThatAWheelBuildsDuringAZoomEnterInTheSameStep, fixed in 3486d6c4: the last row is missing.** A wheel during a zoom builds a row outside the window, a later wheel step brings it in, and it is not painted (row 55 to 59, after step 12). `newRowsStayOutside` asks the frame of the row, but a row of a loop can be a wrapper (group) without a size: its place is always the start of the list, so it counts as outside. Now the views in it are asked. The rule is in the branch since 93862916. On check-wheel-15 the test passes, there every wheel step after the first paints in full (read, not traced).
  This fix is not in check-wheel-20 or 21, the author should take it over.
- Small things that had to follow main: the kept scene notes a view drawn at rest (`drawAtRest`: part, clip, photo, as before), the pause of an animation that keeps its value is given to `again` when it is not a flight, `redraw_alone` of another window paints in full, `hoverAfterScroll` moved to HostedPointer.swift, the cursor is asked from the top screen, dragFiles of the test window.
- The early exit that the zoom branch adds at the top of drawMoving (a pressed tile that fades, `fades.holds`) needs no condition of its own in drawAfresh: `isAtRest` asks isCalm, and that is false as long as any fade runs. The two checks added by this port (a swap, tiles) are behind `look.changes == nil` and `look.children == nil`, or below the paint.
- New in the 56 commits and looked at: native views that move with rows, transitions and keyframes (55de70e1, 88437cb8, 5ab79dc9, c1434d8f) and layers that play (2fce3712) ask for a redraw in every frame they move (LoomHostMotion.isRunning), so these frames are painted. Content over media (7d4298f3) spoils. Views left out of captures (25b9efc1) are in isSettled. Read, no test.
- `lost.py b692297d HEAD bed25979 dc387e29` was read line by line, every missing line of main has its reason above or in 2b.
- **Pictures of media-grid-zoom, main 5985f907 against check-base-2: 240 of 240 steps equal, byte for byte. 227 steps moved**, 12 painted: the ten changes of the columns, and 2 (steps 63 and 183 of the picture run) because the kept scene could not. One step is idle. Main against itself 240 of 240. `ONE=1 tools/pair.sh media-grid-zoom - newmain newmain+ base2`.
- **Pictures of media-grid-fling, search-typing and chat-fling-live, main 5985f907 against check-base-2: 240 of 240 steps equal in each, byte for byte**, main against itself too. chat-stream-burst too: 240 of 240 equal.
- **sticker-grid-fling: check-base-2 is main's run one step apart: step t equals step t + 1 of main in 239 of 239, byte for byte** (unshifted 96 of 240). Main against itself equal in 240 of 240 here. This is what KEY carry found for check-wheel-14 on the old base and verify-cheap for main itself.
- **Counts, main 5985f907 against check-base-2, nothing else running**, media-grid-zoom:

| | mean of 240 | 10 change frames | p99 (third largest) | max | moved | change frames 2, 26 ... 218 |
|---|---|---|---|---|---|---|
| newmain-media-grid-zoom, run 1 | 13.163 (+0.00 %) | 31.397 (+0.00 %) | 39.81 | 47.14 | 0 | 24.5 39.8 47.1 24.6 15.6 30.8 37.7 19.4 29.2 45.1 |
| newmain-media-grid-zoom, run 2 | 13.160 (-0.02 %) | 31.397 (+0.00 %) | 39.82 | 47.06 | 0 | 24.6 39.8 47.1 24.6 15.6 30.8 37.7 19.5 29.2 45.1 |
| base2-media-grid-zoom, run 1 | 4.140 (-68.55 %) | 32.703 (+4.16 %) | 41.22 | 48.46 | 226 | 25.6 41.2 48.5 25.7 16.7 32.3 39.5 20.4 30.3 46.8 |
| base2-media-grid-zoom, run 2 | 4.098 (-68.87 %) | 32.681 (+4.09 %) | 41.25 | 48.35 | 226 | 25.6 41.2 48.3 25.7 16.7 32.3 39.4 20.4 30.3 46.9 |

media-grid-fling:

| | mean of 240 | 10 change frames | p99 (third largest) | max | moved | change frames 2, 26 ... 218 |
|---|---|---|---|---|---|---|
| newmain-media-grid-fling, run 1 | 5.079 (+0.00 %) | 5.192 (+0.00 %) | 9.99 | 13.38 | 0 | 6.4 3.9 8.6 4.0 8.7 4.2 4.1 4.0 3.9 4.2 |
| newmain-media-grid-fling, run 2 | 5.076 (-0.05 %) | 5.188 (-0.07 %) | 10.36 | 13.37 | 0 | 6.4 3.9 8.5 4.0 8.7 4.2 4.1 4.0 3.9 4.2 |
| base2-media-grid-fling, run 1 | 5.078 (-0.01 %) | 5.107 (-1.64 %) | 10.64 | 13.46 | 0 | 5.6 3.8 8.6 4.0 8.7 4.2 4.1 4.0 3.9 4.2 |
| base2-media-grid-fling, run 2 | 5.076 (-0.06 %) | 5.191 (-0.02 %) | 9.95 | 13.46 | 0 | 6.4 3.8 8.6 4.0 8.7 4.2 4.1 4.0 3.9 4.2 |

  **media-grid-zoom 13.16 to 4.12, 69 % less in the mean, 226 steps moved. Not met: the change frames are 4.1 % ABOVE main (31.40 to 32.69), all ten of them, max 47.1 to 48.4, p99 39.8 to 41.2.** On bed25979 with check-wheel-10 it was 1.9 % above. media-grid-fling is equal to main, 0.0 % in the mean, no step moved.
- **Complete LoomDesktop suite on 3486d6c4: 3907 run, 3 skipped, 0 failed** (`suite.sh Devkit/desktop port2 3`, debug, 3 processes beside a Release build). In it all 41 SceneCarryTests, AnimationTests, RestingPaintTests and BlendReachTests. No test failed, so there is nothing to repeat on main.
- `cargo test --lib --features capture` on 3486d6c4: 933 passed, 0 failed, 18 ignored. On check-base-1 with check-wheel-20, on 2700c9db: 907 passed, 0 failed, 18 ignored.

## 3. Tests on the port, check-base-1 (debug, main 2700c9db + 226f33dd + check-wheel-15)
- Compiles, library and tests. `cargo test --locked --lib --features capture` in Devkit/gpui: 905 passed, 0 failed, 18 ignored.
- AnimationTests: 123 run, 0 failed.
- LoomDesktop suite complete (`suite.sh Devkit/desktop port1 3`, 3 processes beside a Release build): 3743 run, 3 skipped, 6 tests failed, all in SceneCarryTests. That class is not on main, so they cannot be run there. They are the same six with the same numbers that KEY apps reports for check-wheel-15 on bed25979 (verify-apps):
  - wrong picture: testAPictureThatIsNotDrawnOutsideTheWindowIsShownWhenItFliesIn, VoiceBlob after step 21 and Slider after step 23 (check-wheel-16 is the fix), and Scene3D 0 of 8 moved steps.
  - only too few moved steps: tap 2/4 twice, kept again after a tap 5/24, pressed beside a view 5/24, tap starts the zoom in a view 0/18, rounded list 0/12.
- The suite was built from ec40a0b7. The pushed head 4f3bd1ca differs only in SceneCarryTests.swift (the next point). Of the newer test file only the clock test was run again: passed.
- testTheClockMovesOnInACarriedFrame moved 0 steps at first. Traced: `Desktop.main` is a lazy static, and making it sets `RenderWindows.current` to itself. Here that happened inside the first play of the process and took the window of the test away, so `mayCarry` was false. An app makes it at launch (read). play() now makes it before it sets its own window.
- Lines: `lost.py 226f33dd HEAD bed25979 ffe6a0de` lists each line of main that the port lacks and that check-wheel-15 did not take out itself: 9 lines, all explained in 2b.

## 2. The port: check-base-1
A merge commit (check-again-0 with check-wheel-15), then six small commits.

### 2a. What was looked at because it is new in main and could change a kept scene without a change of state
"Painted" = the kept scene is given up. The commits are only read here unless a test is named.

| new in main | what it does to a kept scene |
|---|---|
| a166c34e spinner turns without a paint (loom_path_cycle) | a moved frame has no cycles, the spinner would stand still. The Swift side already calls `spoil`, which ends the kept scene; the Rust side now ends it too. Test: testASpinnerTurnsBesideAZoom |
| deefbd80 LoomScreenFrames, loom_host_link | not known to `carried_frame`, a step of the app that is due would have been moved over. FIXED: a due link paints. No test |
| 63bb3b2f changed text, page, picture | it asks for frames through `again`, but a swap outside the window does not. FIXED: a swap ends the kept scene. Test: testTextsPagesAndViewsThatChangeDuringAZoomAreShown |
| 70f972da views without a transition fade | in `transitions`, a scene with one is not kept. FIXED: rows that a wheel builds in a moved frame and that enter or leave are painted in the same frame. Tests: the same one and testRowsWithATransitionThatAWheelBuildsDuringAZoomEnterInTheSameStep |
| 32880bab decorations of hosted text (tiles) | tiles are cut at the window and set on whole pixels, so they cannot be moved. FIXED: they have to rest. No test |
| 1b460df8 emoji in text | plays by its place in the window. FIXED: has to rest, and is not painted late. No test |
| 7b555569 hidden text of hosted views, layers in place | dust spoils already; layers are cut at the window. FIXED: they have to rest. No test |
| ced9e011 letters that zoom | `is_painting` is false in a late paint, a zooming text would not say that it zooms. FIXED: a late paint counts as painting. No test |
| 3c65519b scroll bars follow the skin | strength and hold time are read at the time of the frame, the bar is painted alone in each moved frame |
| e9bb792f wallpaper, 7fa7ddd0 and 5cb34c54 instances and glyph atlases, a59d0a89 story rings, 90152c8d plates | wallpaper spoils; instances are pixels, which end the kept scene; a ring is a path under a clip, which is given up when it moves |
| 36139f0f replaced screens, 29869a96 removeLayerAnimations | go through a redraw, so a full frame |
| 5b499602 and f903242d scrollPath | Mac only, not in Devkit/desktop |
| fe8d9b96 caches at rest | gpui windows of the Mac (BridgeV2), not the desktop stage |

### 2b. Conflicts
| place | kept | why |
|---|---|---|
| Animations.swift, `land` / `dropMotions` | both | two new functions at one place |
| Animations.swift, `found` | check-wheel-15 | it does not write the kept answer when there is no motion and no change, otherwise the same |
| Animations.swift, `moves` (no conflict shown) | check-again-0 | the merge took the older form of the branch and undid half of the repair, 8e431c56 brings it back |
| Animations.swift, first look, twice | check-again-0 | KeptLook is the repair, `lands` is new in main |
| Animations.swift, short way | check-again-0 plus `isKept: !dressing` | the guards for path and svg have no effect (verify-cheap section 6), a kept scene needs isKept |
| DesktopStage.swift | both | mountEmoji of main, hostAwaited of the branch |
| Look.swift | main | the branch only had the isNull spelling of #3581, main has it too and split the line for turnsExactly |
| Painter.swift, indicator and scroller | main's drawing with the time argument of the branch | the skin rules of 3c65519b are kept, a moved frame needs its own time |
| Painter.swift, `entering` (no conflict shown, does not compile) | `swapSide` | main replaced the variable |
| window.rs, `forget` | both | separate values |
| window.rs, `staged_at` (no conflict shown) | main's place of it | both had added the same function |
| stage/carry.rs (no conflict shown) | Frame::clear and the new field `time` of a scene | main added both |

## 1. main 2700c9db and 226f33dd
Release packages of both are built (`prepare.sh 226f33dd again`, `prepare.sh 2700c9db main`), no compiler error, nothing had to be fixed. 226f33dd compiles.
**Pictures: 226f33dd is equal to main in 240 of 240 steps, byte for byte, in media-grid-zoom and in media-grid-fling.** Main against itself 240 of 240 in both. `ONE=1 tools/pair.sh SCENE - main main+ again`. 

**Counts, nothing else running** (callgrind, user instructions of the main thread, M per step; `JOBS=3 tools/count.sh PKG:SCENE:QUIET=1 ...`, `scripts/base.py`; in brackets against the first run of main):

| | mean of 240 | 10 change frames | p99 (third largest) | max | moved | change frames 2, 26 ... 218 |
|---|---|---|---|---|---|---|
| main-media-grid-zoom, run 1 | 13.195 (+0.00 %) | 31.145 (+0.00 %) | 39.85 | 46.20 | 0 | 25.1 39.9 46.2 24.2 15.3 30.7 37.1 19.1 29.1 44.8 |
| main-media-grid-zoom, run 2 | 13.196 (+0.00 %) | 31.156 (+0.04 %) | 39.88 | 46.22 | 0 | 25.1 39.9 46.2 24.2 15.3 30.7 37.1 19.1 29.1 44.8 |
| again-media-grid-zoom, run 1 | 13.069 (-0.96 %) | 30.968 (-0.57 %) | 39.81 | 45.83 | 0 | 25.2 39.8 45.8 23.9 15.0 30.5 36.7 18.8 29.3 44.7 |
| again-media-grid-zoom, run 2 | 13.061 (-1.02 %) | 30.950 (-0.63 %) | 39.81 | 45.90 | 0 | 25.2 39.8 45.9 23.9 15.1 30.5 36.7 18.8 28.9 44.6 |

media-grid-fling:

| | mean of 240 | 10 change frames | p99 (third largest) | max | moved | change frames 2, 26 ... 218 |
|---|---|---|---|---|---|---|
| main-media-grid-fling, run 1 | 5.315 (+0.00 %) | 5.454 (+0.00 %) | 10.43 | 14.22 | 0 | 6.8 4.0 9.3 4.1 9.2 4.4 4.3 4.1 4.0 4.3 |
| main-media-grid-fling, run 2 | 5.323 (+0.14 %) | 5.400 (-1.00 %) | 10.38 | 14.21 | 0 | 6.8 4.0 9.1 4.1 8.9 4.4 4.3 4.1 4.0 4.3 |
| again-media-grid-fling, run 1 | 5.309 (-0.12 %) | 5.443 (-0.21 %) | 10.37 | 14.21 | 0 | 6.8 4.0 9.4 4.1 9.1 4.4 4.3 4.1 4.0 4.3 |
| again-media-grid-fling, run 2 | 5.308 (-0.14 %) | 5.426 (-0.51 %) | 10.38 | 14.21 | 0 | 6.8 4.0 9.1 4.1 9.2 4.4 4.3 4.1 4.0 4.3 |

**226f33dd: media-grid-zoom 1.0 % less in the mean, 0.6 % less in the change frames** (expected were 1.1 % and 0.7 %), max 0.7 % less. media-grid-fling 0.05 to 0.28 % less, main against itself differs by 0.14 %, so inside or just outside the scatter, and not dearer.
