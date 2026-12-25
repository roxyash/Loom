# notes: check-notes-0 (96373ede) on main 82acdb12

Newest first. Machine: x86_64, 4 cores, Ubuntu 24.04, Swift 6.2.3 of the image swift:6.2.3-noble, Rust 1.100.0.

## 8. Final state: check-notes-6 (1f257a26)
Counts, `count.sh notes6:SCENE`, main and main2 from the runs above, M instructions of the main thread, 240 steps:

| scene | main | main2 | notes6 | mean to main | p99 main / notes6 | max main / notes6 |
|---|---|---|---|---|---|---|
| media-grid-zoom | 12.680 | 12.665 | 8.295 | -34.6 % | 39.89 / 41.40 | 46.55 / 48.64 |
| media-grid-fling | 17.203 | 17.258 | 17.244 | +0.2 %, inside main2 | 22.54 / 22.42 | 24.31 / 24.73 |
| search-typing | 10.890 | 10.895 | 10.944 | +0.5 % | 46.65 / 46.69 | 52.78 / 52.92 |
| chat-fling-live | 9.050 | 9.050 | 9.070 | +0.2 % | 30.12 / 30.15 | 137.43 / 137.40 |
| sticker-grid-fling | 15.338 | 15.334 | 15.369 | +0.2 % | 29.02 / 29.07 | 29.77 / 29.82 |

Zoom: median 4.931 against 12.066, change frames 32.318 against 32.388, step after them 14.574 against 16.211.

Goal of the task: mean far under main YES, change frames not above main YES (-0.2 %), p99 NO (+3.8 %), max NO (+4.5 %, step 50). Other scenes not dearer than the scatter of main: media-grid-fling yes, the other three NO, by 0.2 to 0.5 %.

Pictures, `pair.sh`, machine idle: media-grid-zoom 240 of 240 in two runs with 179 moved steps, media-grid-fling 240, search-typing 240 (both without moved steps, so they only show that painting is unchanged). sticker-grid-fling and chat-fling-live: main itself has two versions of these scenes. Stickers: 4 of 12 main runs and 2 of 6 notes6 runs show the second, no third one. Chat: 1 of 4 main runs in the last round shows the second, notes6 equals the other three.

Tests on 1f257a26: `cargo test --lib --features capture` 852 pass, 0 fail, 13 ignored. LoomDesktopTests 3534, 0 fail, 2 skipped, with 7 of 7 SceneCarryTests. testATurnedPictureAndAFadeReachTheScreen passes on the idle machine, its earlier failures came with a loaded one.

### For check-carry-4 (c96cba68), by READING only, not built and not run
It contains the notes commit and d5d9531b, but three places look as they did here before the fix:
1. Painter.swift:930 and :1009 still ask `carry.isLate`: photos inside a late part are asked for a step early. Fix here: 7da66731.
2. SceneCarry.swift:51 still forgets the parts that left after the change was recorded: wrong pictures from step 217 on here. Fix and test: 1f257a26.
3. Painter.swift:891 still paints every row with pictures while only a scroll slides: media-grid-fling was 6.7 % dearer here. Fix: fdf518e6.
Merging check-notes-6 into check-carry-4 conflicts in Animations, Painter, SceneCarry, SceneCarryTests and carry.rs, so these three are better taken one by one.

### Not done
- The root suite, SurfaceLifecycleTests and WindowsClipboardTests did not run. No wall times, no macOS, no Windows.
- The package carry is check-carry-2 (7de3d2e9), not 3d4908ee.
- Order of the full steps that remain in the zoom (60 a): 10 changes, wheel steps and steps in which photos are announced. Not split further.

## 7. check-notes-5 (6553ab36) measured, one more picture bug, fixed on check-notes-6
Counts, `count.sh notes5:SCENE ...` (main run again for the zoom), M instructions:

| scene | main mean | notes5 mean | difference | main p99 / max | notes5 p99 / max |
|---|---|---|---|---|---|
| media-grid-zoom | 12.680 | 8.433 | -33.5 % | 39.89 / 46.55 | 41.38 / 48.60 |
| media-grid-fling | 17.203 (main2 17.258) | 17.285 | +0.5 % (+0.2 %) | 22.54 / 24.31 | 22.82 / 24.73 |
| search-typing | 10.890 | 10.940 | +0.5 % | 46.65 / 52.78 | 46.88 / 52.84 |
| chat-fling-live | 9.050 | 9.071 | +0.2 % | 30.12 / 137.43 | 30.16 / 137.41 |
| sticker-grid-fling | 15.338 | 15.367 | +0.2 % | 29.02 / 29.77 | 29.06 / 29.82 |

- Zoom: median 5.640 against 12.066, change frames 32.246 against 32.388, step after them 12.899 against 16.211. p99 +3.7 %, max +4.4 %: these two are still ABOVE main.
- Pictures of the zoom: 179 of 240 steps moved, but only 217 of 240 equal, all steps from 217 on differ, in three runs. A real bug: a tile leaves the window during moved frames, the next change records where its square and photo were, and only then `SceneCarry.settle` cleaned up the parts that left and threw this record away with them. They jumped to the new size instead of flying there.
- Fix on check-notes-6: parts that left at least one frame ago lose their motion before the change is recorded, as in main. New test testATileThatLeftDuringAZoomComesBackFromItsPlace fails without the fix and passes with it. Random search (tools/search.swift): 1 of 80 sequences differed without it, 0 of 200 with it.
- Other scenes, `pair.sh SCENE - main main+ notes5`: media-grid-fling 240 of 240. search-typing: notes5 equals main 240 of 240 while main+ equals neither (0 of 240). chat-fling-live: main+ and notes5 are equal in 240 of 240, main differs from both in 131. So main itself has two versions of these scenes. sticker-grid-fling: main+ equals main in 240, notes5 only in 96: being repeated.
- LoomDesktop suite on 6553ab36 (3532 tests of LoomDesktopTests plus the new one): 1 test fails, testATurnedPictureAndAFadeReachTheScreen again, beside running counts.

## 6. Step by step to check-notes-5 (6553ab36)
All `count.sh`, media-grid-zoom, M instructions, the same main run for all:

| package | commit | mean | median | changes | next | p99 | max |
|---|---|---|---|---|---|---|---|
| main | 82acdb12 | 12.662 | 11.976 | 32.371 | 16.106 | 39.85 | 46.52 |
| notes | 20bb57fd | 12.373 | 11.256 | 31.552 | 13.328 | 40.05 | 50.94 |
| notes2 | 856c043f, radius | 11.183 | 10.435 | 32.884 | 14.505 | 42.40 | 50.56 |
| notes3 | fddb3b4c, late parts | 10.480 | 10.017 | 32.903 | 15.132 | 42.51 | 50.69 |
| notes4 | fdf518e6, cheaper questions | 10.592 | 10.123 | 31.933 | 13.862 | 41.35 | 48.44 |

- Pictures of notes3, `pair.sh media-grid-zoom 28,30,32,34,36,74,98 main main+ notes3`: main+ and notes3 both equal in 240 of 240 steps, 98 moved. This confirms the cause of section 4.
- Split of step 50, main against notes2 (tools/split.py, tools/callers.py): 4.0 M more, most of it `Motion.changesInk`, asked 2592 times, each time copying nine tracks with an exclusivity check (+1.6 M for `swift_beginAccess` below it), and a second look into the dictionary of motions. 1221e14f stores the answer once per element and frame: step 50 goes from 50.56 to 48.44.
- What is left in step 50 (+1.9 M, +4 %) has no single owner: memcpy 0.3, exclusivity 0.25, retain and release 0.26, SceneCarry.enter and leave 0.19, and smaller ones. `@exclusivity(unchecked)` would remove a part, but the repository counts it as unsafe, so it is not used. The next cheap place is the motion of an element in a change frame, which is what KEY cheap works on (same functions), so it is not done here a second time.
- media-grid-fling: notes was 6.7 % dearer because a scroll that slides counts as a flight, and then every row with pictures was painted instead of replayed (from f50a95b7 of check-carry-2, so check-carry-2 should have it too, not measured). fdf518e6 does that only while tiles fly: main 17.203, main2 17.258, notes4 17.259. p99 22.54 / 22.56 / 23.92: still 6 % above main.
- Two last reasons for lost flights, found with the trace in 240 steps: a row outside the window under a scroll that slides (7dd4824f), and a photo that is waited for in a part that was painted late a second time (6553ab36). With both the trace shows no lost flight in 240 steps and 150 moved. Package notes5 is being built.
- SceneCarryTests: 6 of 6 pass on fddb3b4c and on fdf518e6. `cargo test carry`: 14 of 14 on 6553ab36.

## 4. After the radius fix (check-notes-2, 856c043f, package notes2)
`count.sh notes2:media-grid-zoom main:media-grid-zoom`, M instructions:

| package | mean of 240 | median | changes | next | p99 | max |
|---|---|---|---|---|---|---|
| main | 12.662 | 11.976 | 32.371 | 16.106 | 39.85 | 46.52 |
| notes2 | 11.183 | 10.435 | 32.884 | 14.505 | 42.40 | 50.56 |

- mean 11.7 % under main, but change frames 1.6 %, p99 6.4 % and max 8.7 % ABOVE main.
- Moved steps: 103, 99 and 100 of 240 in three runs, before 12.
- Pictures: NOT equal. Steps 32, 34, 36 differ from main in all three runs. Steps 2, 26, 28, 29, 74, 98 differ in some; main+ against main differed at 2, 74, 98, 122 in one run beside a build, so those can be photo timing.
- Cause of 32, 34, 36, a bug of the notes commit that the radius had hidden: while a late part is painted, `carry.isLate` made everything INSIDE it seen. The photo of a tile outside the window was asked for one step before main asks for it (22 of 250 requests in the trace, all at moved steps), so it is there one step early. Fix on check-notes-3 (first commit): only the resumed part itself skips the test.
- Second cause of lost flights (98, 122, 194, 218, letter c at the next step): a row outside the window is skipped with a `rest`, and a rest under the grid, which flies itself, ends the scene. Fix on check-notes-3 (second commit).
Both are being tested.

## 5. Other scenes with notes (20bb57fd), mean of 240 steps, M instructions
`count.sh` with main, main2, notes for each scene.

| scene | main | main2 | notes | notes to main | p99 main / notes | max main / notes |
|---|---|---|---|---|---|---|
| search-typing | 10.890 | 10.895 | 10.939 | +0.4 % | 46.65 / 46.71 | 52.78 / 52.84 |
| media-grid-fling | 17.203 | 17.258 | 18.354 | +6.7 % | 22.54 / 24.66 | 24.31 / 24.95 |
| chat-fling-live | 9.050 | 9.050 | 9.069 | +0.2 % | 30.12 / 30.17 | 137.43 / 137.38 |
| sticker-grid-fling | 15.338 | 15.334 | 15.370 | +0.2 % | 29.02 / 29.06 | 29.77 / 29.82 |

All four are above the scatter of main against main2 (up to 0.3 %, for search and chat under 0.05 %), media-grid-fling clearly. Pictures of these scenes: not compared yet.

## 3. media-grid-zoom: only 12 of 240 steps move, the goal is NOT reached
Packages: main 82acdb12, main2 = the same package copied, carry 7de3d2e9, notes 20bb57fd.

Counts, `count.sh notes:media-grid-zoom carry:media-grid-zoom` and `count.sh main:media-grid-zoom main2:media-grid-zoom`, table by tools/changes.py. M user instructions of the main thread. Changes = mean of the 10 dearest steps of main (2, 26, 50, 51, 74, 122, 146, 194, 218, 234), next = mean of the steps after them, p99 = third largest.

| package | mean of 240 | median | changes | next | p99 | max (step 50) |
|---|---|---|---|---|---|---|
| main | 12.661 | 12.065 | 32.343 | 16.251 | 39.83 | 46.52 |
| main2 | 12.665 | 12.070 | 32.375 | 16.216 | 39.87 | 46.54 |
| carry | 12.484 | 11.212 | 31.427 | 13.117 | 40.17 | 52.36 |
| notes | 12.373 | 11.256 | 31.552 | 13.328 | 40.05 | 50.94 |

- mean of notes: 2.3 % under main. Not far under it.
- max: 9.5 % ABOVE main (step 50), p99 0.6 % above main. Main against main2: 0.03 to 0.1 %.
- The ten steps are not all column changes: 51 and 234 are among them, 98 and 170 are not.

Pictures, two runs of `pair.sh media-grid-zoom`, main as reference:
- First run, beside four running counts: main+ 240 of 240, carry 239 (step 2 differs), notes 239 (step 74 differs). Raw pictures of those steps were not kept.
- Second run, on 2,26,50,74,98,122,146,170,194,218, beside one build: main+, carry, notes and notes+ all 240 of 240 equal. So the two differences did not come back. A photo that arrived a step later under load would explain them, that is a guess and not shown.
- Moved steps: notes 12 (50 to 59, 71, 72), all others a. carry has the same 12.

Why only 12 steps move (throwaway trace in a debug build, `--bench media-grid-zoom`):
- The kept scene ends in 9 of the 10 column changes, each time in `Painter.fly`: the tile is `dressing`, and only its corner radius runs. The scene has `cornerRadius(columns < 9 ? 8 : 2)`. Changes 2, 74, 122, 146, 194 cross the 9 columns. The 0.3 s of the radius last longer than the 24 steps to the next change, so 26, 98, 170 and 218 are hit as well. Only 50 is a pure flight. Nothing opens the scene again before the next change.
- The tile has no fill, border, clip or shadow, so nobody sees this radius. Fix on `check-notes-2`: a radius of an element that draws nothing itself does not end the flight. In test and being built.

## 2. Tests, code of check-notes-1
- `cargo test --lib --features capture` on d5d9531b: 852 passed, 0 failed, 13 ignored (342.91 s beside three builds). `a_sound_is_decoded_once_and_broken_data_is_not_kept`, known to fail on main, passes here.
- The five commits of check-carry-2 (7de3d2e9) are cherry-picked: the notes port keeps the same causes that end a kept scene. One conflict, `Painter.fly`, solved by hand. State now: 20bb57fd. Because of this the package `carry` in this file is check-carry-2 (7de3d2e9), not 3d4908ee: so the two differ only in the notes.
- SceneCarryTests on 20bb57fd (debug, one process for each test): 5 of 5 pass, carried pictures equal painted ones.
- Complete suite of Devkit/desktop's LoomDesktopTests on 20bb57fd, debug, in two processes beside two Release builds: 3532 tests, 2 skipped, 1 failure: `DesktopStageTests.testATurnedPictureAndAFadeReachTheScreen` (DesktopStageTests.swift:3129, 56 instead of 128 +/- 40). Alone twice, with the machine still loaded (load 11 on 4 cores), it fails both times with 85 and 170 instead of 128. The test reads a fade of real time after 0.1 s, so a busy machine is a likely cause, but that is not shown yet: it will be repeated on the idle machine, and on main if it still fails.
- SurfaceLifecycleTests and WindowsClipboardTests (13 tests), and the root suite: not run.

## 1. Compile (13:02 UTC)
- Rust, debug with tests, `cargo test --locked --lib --features capture --no-run`: 96373ede compiles as it is, no error.
- `carry` tests on 96373ede: 11 pass, 3 FAIL, all at stage/carry.rs:946 (assert_same): `a_carried_grid_is_the_grid_that_would_be_painted`, `a_grid_interrupted_at_any_moment_stays_where_it_would_be_painted`, `a_photo_that_arrives_during_a_flight_is_shown`. The photo of a tile keeps its old width and height while the tile changes its size.
- The code was wrong, not the tests. `Carry::place` looks up the flight with the number of the NEXT new part. When a postponed part is painted late, its own Enter took the flight of its first child, and `enter` then ignored it because it only resumes the known part. Fix: d5d9531b on `check-notes-1`, one line. After it: 14 of 14 `carry` tests pass.
- Swift, `swift build --build-tests` (debug): the program itself compiles on 96373ede without an error. The TEST target does not: Tests/LoomDesktopTests/SceneCarryTests.swift:108 and :172, `error: ambiguous use of 'loom_host_redraw()'` (one candidate in LoomDesktop/RenderWindow.swift:87, one in CLoomHost). Correction: an earlier push of this file said Swift compiles without an error; the test target had not been reached then, because the library was missing. Fix: `CLoomHost.loom_host_redraw()` in both lines, a test change only. Being built now.
