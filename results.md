# KEY fling: media-grid-fling, newest first

Short: 5.244 to 2.595 M per step on main bed25979 (50.5 % less), all 240 pictures equal byte for byte, branch check-fling-4 (5713b46a). check-fling-5 is the same on the newest main in few commits.

Now (18:50 UTC): check-fling-5 is final (7109d193, tests and the guard table are in). Counts are running alone on the machine, since 18:50, then the other scenes and memory.

Machine: Ubuntu 24.04 x86_64, 4 cores, swift:6.2.3-noble (docker), Rust 1.100.0. Numbers are user instructions of the main thread under callgrind, M = million, mean over all 240 steps unless said otherwise. No times.

## 10. check-fling-5: the end state on the newest main

Base 5985f907 (the commit after b692297d, which does not compile on Linux). Six commits. The four Rust ones were built and tested one by one. The fifth was built alone too, with 386 tests of rows, headers, pointer, swipes and transitions, 0 failures:

| commit | what | library tests of this commit alone |
|---|---|---|
| 9c2f9c20 | A quad under an opaque picture of the same size is not drawn | 907 passed, 0 failed |
| 7217394f | A kept picture is marked without its variants, one that is put away is only counted | 911 passed, 0 failed |
| 3072a443 | A row can be recorded whole and replayed across the edge of the window | 913 passed, 0 failed |
| 7b090a91 | The start of a scene that is as it was is kept as a view and not painted again | 924 passed, 0 failed |
| bdbf1be5 | The pinned header of a loop is worked out once per frame, a wheel passes over rows out of its reach | Swift |
| 7109d193 | Rows of a loop that are as they were are replayed as one stretch | Swift |

Pictures of media-grid-fling, `ONE=1 tools/pair.sh media-grid-fling - base five`: 240 of 240 equal, byte for byte.

What the port needed beside the conflicts (Painter.swift, Screen.swift, window.rs):
- **A wrong picture, found while reading and proved by a test:** main has custom emoji inside text since 1b460df8, and a row asks them for a new picture before it is replayed. The band did not. An emoji that arrived later was not shown while its row was in a band. Now a row with an emoji stays out of the band (`row.emoji.isEmpty`), testAnEmojiThatArrivesIsShownInABand fails without it.
- `loom_host_redraw_window` is new and goes past `loom_host_redraw`. It counts as news too, else a picture for one window could stay old.
- `skipsContainers` and the plain way of `drawChildren` as in be5ba68b, `entering` is `swapSide` now.
- Fewer conditions than in check-fling-4: those the band shared with the single row (`clips`, `blend`, `frame`, `mixing`, hovered and lively rows) are asked in one place, `setting(of:in:on:)`. `isListing`, the exact frames, the turn, `fits` and an empty setting were asked twice and are gone.

### Suites on check-fling-5

| suite | result |
|---|---|
| Rust library, `cargo test --locked --lib --features capture` | 924 passed, 0 failed, 18 ignored |
| LoomDesktop, all 317 classes, `tools/suite.sh` | 3,873 tests, 0 failures, 2 skipped (testReadingAHundredRowsIsShort, testTheSettingsScreenOfTelegramOpensThePeerPage) |
| root package, LoomTests and Loom3DPhysicsTests as in xplat.yml, and LoomToolsPortableTests | 4,586 tests, 2 skipped, 1 failure, repaired |

The failure was mine: `OneImplementationRatchetTests.testEveryDesktopFileIsListed` wants a line in Tests/Fixtures/one-implementation.json for each new file of LoomDesktop. RowBand.swift has one now, under drawing. That file is a list of sources, no fixture of a bench. LoomUIPortableTests did not run, the names of all its tests are too long for one command line.

## 9. Collisions, `git merge-tree`, no merge

With check-wheel-6 (3dedac93), 5713b46a collides in 5 files:

| file | place | which one |
|---|---|---|
| CLoomHost/include/loom_host.h | after loom_replay | both: `loom_replay_across` and the `loom_carry_` calls |
| LoomDesktop/Painter.swift | paint, before startRows | both: first `news` and `framePins`, then the block that begins the kept scene |
| LoomDesktop/Painter.swift | draw, isAway | the wheel's `passOver`, with the note for the band before it (`openBand?.isAway = true`) |
| LoomDesktop/Painter.swift | hosted | both: `carry.wait` in the else, `marksNext` with the next time |
| stage.rs | end of begin | both lines |
| stage/replay.rs | `moves` | the wheel's `pub(super)`, `shared` stays beside it |
| window.rs | advance | the wheel's `carried_frame(...).or_else(stage_frame)`, then `same_start` on its result |

Not seen by git, read in the code: while a kept scene is open (`carry.isOpen`) the band has to step aside, one more condition in the first guard of `drawBand`. `Carry` takes over the clip of a copied item as it is, but a row recorded whole keeps its uncut clip in `Frame.cuts`, so a slide would move a cut clip.

With check-search-1: ce0ca7ca is not in origin any more, the branch is e31b8079 now. 5713b46a collides in Painter.swift, stage.rs, stage/replay.rs and window.rs, but the last three only with the newer main under it. check-fling-5 collides in one place, Painter.swift before startRows: the search's lines win (`isMoving`, `leavesLast`, its `skipsContainers`), `news` and `framePins` are added after them. The band asks for running transitions row by row, it can take the search's `isMoving` for its `hasLeaving`.

check-fling-5 with check-wheel-6 also collides in Animations.swift, DesktopStage.swift and Look.swift. Those three are the wheel branch against the newer main, not this work.

## 6. Other scenes, 5713b46a against main bed25979

`tools/count.sh main:SCENE fling11:SCENE` and `tools/pair.sh SCENE - main main+ fling11`. Mean of 240 steps in M.

| scene | main | 5713b46a | change | pictures equal |
|---|---|---|---|---|
| media-grid-zoom | 12.649 | 12.631 | -0.15 % | 240 of 240 |
| chat-fling-live | 8.224 | 8.193 | -0.38 % | 240 of 240 |
| sticker-grid-fling | 8.378 | 8.128 | -2.98 % | 240 of 240 |
| emoji-picker-fling | 12.393 | 11.759 | -5.11 % | 240 of 240 |
| search-typing | 9.918 | 9.920 | +0.02 % | 240 of 240 |
| chat-stream-burst | 13.279 | 13.293 | +0.11 % | 240 of 240 |
| media-grid-fling, GPUI_RENDERER=cpu | not counted | not counted | | 240 of 240 |

main against main is 240 of 240 in every scene. None is dearer by more than 0.2 %. 17a7a1e3 was 0.7 % dearer in search-typing, 5713b46a (the band rests when it keeps few rows) is what repairs that. Each scene was counted once, only the fling more often.

## 5. Last state: check-fling-4 5713b46a, 50.5 % less than main

Main and the last state counted beside each other on a quiet machine: `JOBS=2 tools/count.sh main:media-grid-fling fling11:media-grid-fling`. Both sides were counted twice this way and gave the same mean to 0.001.

| | mean 240 | median | p95 | p99 | max |
|---|---|---|---|---|---|
| main bed25979 | 5.244 | 4.199 | 9.26 | 10.22 | 14.18 |
| check-fling-4 5713b46a | 2.595 | 1.406 | 7.30 | 9.31 | 13.71 |

| kind of step | steps | main | 5713b46a | less |
|---|---|---|---|---|
| rest | 146 | 4.092 | 1.347 | 67 % |
| rest with selection | 28 | 4.670 | 1.963 | 58 % |
| landing | 6 | 6.445 | 4.969 | 23 % |
| scroll | 48 | 7.878 | 5.305 | 33 % |
| scroll with selection | 12 | 9.453 | 7.231 | 24 % |

Pictures: 240 of 240 equal to main, byte for byte. main against main 240 of 240.

The two commits after 17a7a1e3: items replayed in their place are known to be the same and are not compared, a picture that is put away is only counted, and a band that keeps fewer than a quarter of its rows rests for 8 to 32 frames. The last one is there because search-typing, where no row can be kept, was 0.7 % dearer (9.918 to 9.989) with 17a7a1e3.

## 4d. check-fling-4: under half of main

Pictures of each line: 240 of 240 equal to main, byte for byte (`tools/against.sh media-grid-fling - NAME`). The state with wrong pictures between the first two lines is in 4c.

| commit | what | mean 240 | median | p95 | p99 | max |
|---|---|---|---|---|---|---|
| bed25979 | main | 5.325 | 4.352 | 9.05 | 10.89 | 14.18 |
| 32b500d7 | check-fling-3: the unchanged start of the scene is a kept view of GPUI | 3.279 | 1.961 | 8.10 | 9.79 | 14.10 |
| 2a686a35 | a row in the window is recorded whole and moves across the edge, a photo that arrives does not postpone the recording, recordings do not all expire in one step | 2.876 | 1.638 | 7.65 | 9.70 | 14.14 |
| a5830093 | the pinned header is worked out once per frame | 2.856 | 1.629 | 7.14 | 9.43 | 13.96 |
| 17a7a1e3 | a kept picture is marked without a hash set, a wheel looks for a slider only where the document has one | 2.642 | 1.470 | 7.29 | 9.33 | 13.72 |

By kind, main to 17a7a1e3: rest 4.256 to 1.406, rest with selection 4.813 to 2.023, scroll 7.720 to 5.315, scroll with selection 9.294 to 7.243, landing 6.616 to 5.022.

Scatter: the photos come from a worker of the bench, and in which step they arrive depends on how busy the machine is. In a run beside other work more of them arrive in resting steps (6 such steps in one run, 23 in another) and the mean moves by up to about 0.1. So part of the last line is a quieter machine. Section 5 counts main and the last state side by side. Counted so, 17a7a1e3 was 2.642 against 5.244, which is 49.6 %, not half.

## 4c. check-fling-3 and check-fling-4

- check-fling-3 (32b500d7, on check-fling-2): the start of the scene that is byte for byte the start of the scene before is a view of its own that GPUI keeps while nobody notifies it. While the list rests, that is every tile. Mean 3.279, by kind: rest 1.917, rest with selection 2.563, scroll 6.255. Window::draw of a resting step 0.642 to 0.293. Pictures 240 of 240 equal. All 843 tests of `cargo test --lib --features capture` pass.
- 5302c276 (on that): a row at the edge is recorded whole and moves into the window without being painted again, and a photo that arrives does not postpone the recording of its row. Mean 2.908, scroll 5.359. WRONG PICTURES: 227 of 240 equal. Steps 2 to 6, 46, 50 to 53, 89, 91, 225 differ in 106,892 to 312,688 pixels, largest channel step 228, always the row that comes in at the bottom. Cause: a row within 60 points of the window was recorded without a cut too, so its photos were prepared one step before main does it, and they are visible one step earlier than on main. Not a wrong place and not a wrong pixel of a photo, but not the picture of main. Fixed in the next commit: only a row that is in the window is recorded whole.

Noise of main against main on this machine (`tools/pair.sh SCENE - main main+`): media-grid-fling, media-grid-zoom, chat-fling-live, sticker-grid-fling and emoji-picker-fling 240 of 240. search-typing 0 of 240 in a run beside four builds and counts, 240 of 240 when it ran alone. So search-typing is only compared with little else running.

## 4b. check-fling-2, one idea per commit

Each line is the state of the branch at that commit, counted as in 4a (`tools/go.sh NAME COMMIT`). Pictures: 240 of 240 equal, byte for byte, for each line.

| commit | what | mean 240 | median | p95 | p99 | max |
|---|---|---|---|---|---|---|
| bed25979 | main | 5.325 | 4.352 | 9.05 | 10.89 | 14.18 |
| aee05de3 | the unchanged rows are one stretch | 4.206 | 2.889 | 9.00 | 9.68 | 14.66 |
| b9d61aa2 | entries changed in place | 4.049 | 2.694 | 8.98 | 9.71 | 14.78 |
| c6153fdf | rows with two pictures stay in it, pointer skips loops of rows it misses | 3.664 | 2.197 | 8.88 | 10.12 | 14.30 |
| 3158397e | rectangle under an opaque photo not drawn, a new state of the document is no reason to ask the host for pictures | 3.439 | 2.082 | 8.27 | 9.95 | 14.07 |

By kind at 3158397e: rest 4.256 to 2.143, rest with selection 4.813 to 2.735, scroll 7.720 to 6.305, scroll with selection 9.294 to 8.462, landing 6.616 to 5.277.

What a scroll step still paints alone (step 52, `why.py`): 74 rows, 3.4. A tile is painted about five times before it may be moved: outside the window but within 60 points, cut by the edge, inside for the first time, when its photo arrives, once more because the arrival postponed its recording.

## 4a. First experiment: check-fling-1 aee05de3

A new `RowBand` keeps, for a loop of rows, which rows were painted in the last frame and where. A frame that finds them unchanged replays all of them with one `loom_replay`, moved by the scroll offset. Painted alone, as on main: rows that come within 60 points of the window, rows cut by the edge when they were recorded, rows with a path when the list moves (a path can't be moved, Rust refuses it), the row of the pinned header, rows that changed. Everything around the list is painted as on main.

The picture callback of the host is asked again only if somebody else than the scroll itself asked for a redraw since the last frame. The stamp of every picture is still checked in each frame.

`tools/count.sh fling1:media-grid-fling`, `tools/against.sh media-grid-fling - fling1`

| | mean 240 | median | p95 | p99 | max |
|---|---|---|---|---|---|
| main bed25979 | 5.325 | 4.352 | 9.05 | 10.89 | 14.18 |
| check-fling-1 | 4.206 | 2.889 | 9.00 | 9.68 | 14.66 |

Pictures: equal in 240 of 240 steps, byte for byte. main against main: 240 of 240, so there is no noise in this scene. The letters say f for all steps, because this is no moved scene but a normal frame with a moved list.

By kind: resting step 4.256 to 2.765, resting with new selection 4.813 to 3.834, scroll 7.720 to 7.349, scroll with selection 9.294 to 9.207, landing 6.616 to 5.843.

Why so little while it scrolls (step 5, callgrind): 60 rows are painted one by one, 2.0 of the 6.9. 15 of about 85 tiles on the screen show a play icon. The bench host has no picture for that icon, the first version took such a row for one that waits and left it out of the band in all steps, also the resting ones (0.42 per resting step).

## 3. Lower bound, written down before building

Per step, means of section 2. The scroll view with its rows is about 0.93 of the painter in a resting step (2.235 of 2.387 in step 20).

- 174 steps without a wheel: painter about 2.58, of it list about 2.4. If the list is only moved: 90 to 100 rows, about 300 items, one stretch, 0.05 to 0.15. Saves about 2.3 in each of them, 1.67 in the mean of 240.
- 66 steps with a wheel or landing: painter about 4.1. 190 points per step are a little more than one row of tiles (178), so 10 to 20 tiles must be painted new in every step. At about 40 K each 0.4 to 0.8. Saves about 2.2 in each, 0.6 in the mean.
- Not touched by it: tick 0.38, layout 0.23, Window::draw 0.79, renderer 0.66, glass bar and the rest of the painter 0.15 to 0.3.
- Sum: 5.33 - 2.27 = about 3.1, 43 % less. That is more than the 25 % asked for, and not yet the half (2.66). The next parts are the hit tests of a wheel step (0.9 in 60 steps, 0.22 in the mean) and the walk in the layout.

Way chosen: not `carry-finished-scene`. That one moves parts along a curve to a later time and stops for replayed rows that have pictures. In this scene nothing flies, the list is only shifted or stands still, while the bar in front of it must be painted new each step. So the list alone is kept as one stretch of the last frame (`loom_replay` already moves items) and the rest of the frame is painted as today.

## 2. What a step is made of (main bed25979)

`KEEP=all JOBS=4 tools/count.sh main:media-grid-fling ...`, then `split.py`, `marks.py`.

The bench asks for a wheel step in 60 of 240 steps (steps 0 to 9 of each 45), a landing in 6 (step 10 of each 45, a wheel of 0) and a new selection in every 6th step. It is idle in none: all 240 steps are painted. The 174 steps without a wheel are painted because the counter in the bottom bar morphs and the scroll bar fades; the grid itself stands still in them. This is read from MediaScenarios.swift and Scenario.swift, the painting is measured.

Inclusive cost, mean by kind of step:

| part | all 240 | scroll 48 | scroll+pick 12 | landing 6 | rest 146 | rest+pick 28 |
|---|---|---|---|---|---|---|
| whole step | 5.325 | 7.720 | 9.294 | 6.616 | 4.256 | 4.813 |
| tick (input, hit test, state) | 0.380 | 1.106 | 1.394 | 0.892 | 0.095 | 0.075 |
| layout | 0.232 | 0.555 | 0.960 | 0.064 | 0.064 | 0.284 |
| painter (Swift walk, replay, stage) | 2.990 | 3.945 | 4.802 | 3.656 | 2.528 | 2.842 |
| Window::draw (Scene::paint and gpui) | 0.793 | 0.917 | 0.928 | 1.121 | 0.739 | 0.740 |
| WgpuRenderer::draw (with damage) | 0.655 | 0.811 | 0.832 | 0.694 | 0.590 | 0.638 |

Self cost by owner, mean of all 240: painter 2.075, gpui 0.727, bench 0.694 (nearly all of it the picture callback that a replayed row asks again in every frame), LoomCore 0.671, stage 0.503, wgpu 0.480, driver 0.141.

One resting step (step 20, 3.913): painter 2.387, of it 2.235 is the scroll view with its rows, about 0.15 everything else (bar, glass, scroll bar). Inside the 2.235: `Painter.replay` 0.977 (0.673 of it is the picture callback of the bench), the walk around the rows 1.26.
One scroll step (step 5, 6.870): tick 1.142 of which hit testing 0.902, painter 3.575.

## 1. Baseline of today: main bed25979 (has ce0d1e34)

`tools/prepare.sh bed25979 main`, `KEEP=all JOBS=4 tools/count.sh main:media-grid-fling main:media-grid-zoom main:chat-fling-live main:sticker-grid-fling`, raw numbers in raw/main.

| scene | mean 240 | median | p95 | p99 | max | painted steps |
|---|---|---|---|---|---|---|
| media-grid-fling | 5.325 | 4.352 | 9.05 | 10.89 | 14.18 | 240 |
| media-grid-zoom | 12.655 | 12.076 | 19.58 | 39.85 | 46.52 | 238 |
| chat-fling-live | 8.228 | 7.471 | 15.61 | 29.31 | 136.64 | 240 |
| sticker-grid-fling | 8.379 | 10.120 | 16.56 | 18.09 | 18.54 | 164 |

The task text says 4.1 for media-grid-fling on an older main on arm64. That number and these are not comparable (other machine, other compiler output), and an older main was not counted here.

tools/: the kit, one change: `KEEP=all` or `KEEP=1,2,3` in the environment chooses which callgrind parts reap.py keeps.
