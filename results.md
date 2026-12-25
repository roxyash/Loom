# carry: results

Machine: Ubuntu 24.04 x86_64, 4 cores, 15 GB. Swift 6.2.3 from the Docker image swift:6.2.3-noble (download.swift.org is blocked here), Rust 1.100.0.

# State after the note of 13:58 UTC: main bed25979 against check-wheel-2 e45ad74f
Newest first. The parts below this block are about check-carry-2 on main 82acdb12, before that note. check-carry-3 (corner radius) was pushed just before the note was read: ignore it, 2351d407 does the same.

## check-wheel-14 3c82bbc4 against main bed25979: five scenes and memory
Compiled in Release without a change. 0 steps moved in all five.

| scene | main | main again | 3c82bbc4 | | pictures of 240 |
|---|---|---|---|---|---|
| media-grid-fling | 5.252 | 5.253 | 5.268 | +0.3 % | 240 equal |
| search-typing | 9.917 | 9.921 | 9.916 | 0.0 % | 240 equal |
| sticker-grid-fling | 8.378 | 8.377 | 8.408 | **+0.36 %** | first run one step late, repeated: 240 equal |
| chat-fling-live | 8.226 | 8.228 | 8.229 | 0.0 % | 240 equal with main's second run, see below |
| chat-stream-burst | 13.280 | 13.279 | 13.289 | +0.1 % | 240 equal |

- Fling: from +21.6 % (e45ad74f) and +3.0 % (34ec8498) to +0.3 %. Above the wanted 5.252 by 0.016, change frames, p99 not above main. Main against itself differs by up to 1.3 in single steps here, so 0.016 in the mean is little.
- Does a step still keep a scene? No in the profiles I have (steps 10, 26, 30, 40, 65, 122 of fling and chat-fling-live): loom_carry_begin is still asked once per step in 11 of these 12, but no part is entered. The other steps were not looked at.
- Stickers are the only scene above 0.1 % by more than a trace. Nothing new since e45ad74f (+0.36 %). Largest differences, K per step, steps 26 and 40 (+52 and +64, step 122 +25, idle steps 0): `Painter.hosted` +28.9 with `mediaPicture` -18.5 (a new function of its own, together +10.4), `Animations.found` +11.1 (new), `Painter.draw` +10.1, `Animations.rests` +9.5, a Stage access +7.7. loom_image_push only moved to another module. Lists: functions/sticker-grid-fling-steps-26-40-3c82bbc4.txt.

Pictures that differed:
- Stickers, first run: equal in 96 of 240 only. Step i of main equals step i+1 of 3c82bbc4 in 239 of 239: the whole run is one step late, as the author read. Plain repeat of all three runs: 240 of 240, painted 163, idle 77 on each side.
- chat-fling-live, two rounds: main's first run differs from main's second in 131 steps, 3c82bbc4 equals main's second run in 240 of 240 (round 1; round 2 gives the same numbers against the first run). Looked at in steps 1 and 66: only the dust that hides a spoiler text, 145 to 178 pixels, is scattered in another way. So main differs from itself, not the branch from main. What makes the dust differ I did not look for.
- clean-pair.py here compares shifted by -2 to 2 steps when two runs differ, beside the plain result.

B. Memory, five runs of each side in turns, MB, median (lowest to highest):

| scene | side | VmHWM | private at the end |
|---|---|---|---|
| media-grid-zoom | main | 339.5 (338.4 to 339.9) | 336.0 (334.9 to 336.5) |
| media-grid-zoom | 3c82bbc4 | 339.4 (338.2 to 339.8) | 335.9 (335.0 to 336.2) |
| chat-fling-live | main | 249.1 (248.7 to 249.9) | 245.6 (245.2 to 247.6) |
| chat-fling-live | 3c82bbc4 | 249.7 (247.4 to 250.6) | 246.1 (243.9 to 247.2) |

The ranges overlap: no difference seen.

## check-wheel-9 34ec8498, the other four scenes and the memory, main bed25979
Pictures 240 of 240 equal in all four, 0 steps moved. Mean of 240 steps, M instructions: main / main again / 34ec8498:
sticker-grid-fling 8.378 / 8.377 / 8.410 (+0.4 %), search-typing 9.919 / 9.917 / 9.963 (+0.4 %), chat-stream-burst 13.279 / 13.278 / 13.293 (+0.1 %), chat-fling-live 8.227 / 8.231 / 8.241 (+0.2 %). Small, but all four above the scatter of main (at most 0.004). Files: counts/, shots/, frames/.

B. Memory, `memory.sh SCENE 5 main carry`: five runs of each side in turns, one program at a time, MB, median (lowest to highest):

| scene | side | VmHWM | private at the end |
|---|---|---|---|
| media-grid-zoom | main | 339.3 (338.3 to 340.5) | 335.8 (334.9 to 338.1) |
| media-grid-zoom | 34ec8498 | 339.5 (339.4 to 340.3) | 336.0 (335.9 to 336.8) |
| chat-fling-live | main | 249.0 (248.6 to 250.6) | 245.5 (245.1 to 247.4) |
| chat-fling-live | 34ec8498 | 248.8 (248.4 to 249.9) | 245.3 (244.9 to 247.5) |

No difference beyond the spread of main. Software driver (lavapipe), read every 20 ms and more, so the last value is from shortly before the end. Raw: memory-34ec8498.txt.

## A. check-wheel-9 34ec8498: media-grid-fling, main bed25979
Pictures: 240 of 240 equal, main against itself too, 0 steps moved (240 a).

| | main | main again | e45ad74f | 34ec8498 |
|---|---|---|---|---|
| mean of 240 | 5.247 | 5.250 | 6.379 | **5.404 (+3.0 %)** |
| 10 change frames | 10.55 | 10.40 | 12.45 | 11.13 |
| p99 | 10.22 | 10.46 | 12.82 | 11.42 |
| max | 14.18 | 14.18 | 14.73 | 14.80 |

Most of the loss is gone, but it is NOT back at main's 5.25. What is left, M per step more than main: steps 0, 6, 12... (picked is set) 0.40, all others 0.10 to 0.12 on average, median 0.057 over the 160 steps with step mod 6 above 1.
Step 26 is now 52 K dearer (e45ad74f: 36 K), step 40 57 K (28 K). The carry is CLOSED in steps 26, 40, 65 and 122 (loom_carry_begin is not called, call counts of the profiles) and open in steps 10 and 30. New against e45ad74f in the closed steps, both called from `Stage::replay` and not from `Carry::copied`, though the name of the first says so (its caller in the profile is `Stage::replay`): `partition_point` over the photos of the frame, 90 calls, 7.9 K, and `Vec<(usize, Photo)>::extend`, 5.1 K. So a replayed row copies its photos in every frame, also when no scene is kept and nobody can use them. Asking is_open there would save about 13 K of the 52 K. It is not enough alone. But then a row replayed in the first frame of a flight, from a frame in which the carry was closed, has no photos to bring along, so a frame has to keep them for the next one: that is probably why it is written like this. Not changed by me.

## A. Five scenes, e45ad74f against main bed25979 (scenes.sh, 240 steps each)
Pictures: 240 of 240 equal in all five, main against itself too. No step was moved (m) in any of them, so this checks painted frames only. Main thread, M instructions:

| scene | main | main again | e45ad74f | change frames main / e45 | p99 | max |
|---|---|---|---|---|---|---|
| media-grid-fling | 5.246 | 5.250 | **6.379 (+21.6 %)** | 10.54 / 12.45 | 10.81 / 12.82 | 14.18 / 14.73 |
| chat-fling-live | 8.228 | 8.228 | 8.238 (+0.1 %) | 34.60 / 34.60 | 29.30 / 29.20 | 136.63 / 136.68 |
| sticker-grid-fling | 8.376 | 8.379 | 8.406 (+0.4 %) | 17.51 / 17.55 | 18.09 / 18.12 | 18.53 / 18.60 |
| search-typing | 9.918 | 9.917 | 9.959 (+0.4 %) | 44.25 / 44.17 | 45.57 / 45.51 | 51.86 / 51.67 |
| chat-stream-burst | 13.279 | 13.278 | 13.290 (+0.1 %) | 34.83 / 34.83 | 24.75 / 24.77 | 128.84 / 128.84 |

Main against itself scatters by 0.004 in the mean at most, so the other four are dearer too, by a little.

## Point 2 of STATE 15:10: why a step with a closed carry is 0.03 to 0.04 M dearer
functions.py on the kept profiles of media-grid-fling, steps 26, 40, 65 (parts 57, 71, 96), main against e45ad74f: 35.7, 28.5 and 41.1 K more. (Part 104 itself is not kept by reap.py.) It is not one function. Exclusive, K instructions, step 26:

| more | function |
|---|---|
| +18.8 and -14.0 | `replay::moved` is a call of its own now, on main it is inside `Stage::replay`: together +4.8 |
| +10.7 and -9.2 | `Bounds::intersects` is a call now, on main it is inside `Scene::paint::{closure#1}`: together +1.5 |
| +5.9 | `Painter.draw`, the checks in front of a row |
| +5.6 | `Animations.moves`, 5.8 to 11.4, about twice |
| +3.7 | memcpy |
| +4.4 | swift_retain and swift_release |
| +2.1, +1.5 | `Painter.passOver`, `SceneCarry.hold`, both new |

That the first two are only a question of inlining is read from the numbers, not proven in the machine code. Whole lists: functions/.

## C. Screen reader (done)
Found a defect in e45ad74f and fixed it on check-carry-4 = c96cba68 (one commit on e45ad74f). carried_frame asks access::is_active(), but that only becomes true in the next PAINTED frame. When a reader starts during a flight, no frame is painted until the flight lands, so the tree stays empty that long. Measured with a test window: started in frame 1 or 3 of a flight of 6 frames, the tree was empty up to frame 5 and right from frame 6.
Fix: carried_frame also asks window.is_a11y_active().
Test: window::tests::a_screen_reader_hears_the_places_of_every_frame_of_a_flight, with and without a tick, start in frame 1 and 3, compares the places in the tree with a flight that is painted in every frame. Fails without the fix, passes with it. In the frame of the start itself the tree is empty in the painted flight too, because gpui takes the flag over at the end of a draw.
Checked: the places in the tree of the Rust side, not a real screen reader and not the Swift side of the tree.
Command: `cargo test --locked --lib --features capture -- a_screen_reader_hears a_flight_carries a_redraw_that pointer_input_keeps` in Devkit/gpui, 5 passed. The complete Rust suite on this commit: 858 passed, 0 failed, 13 ignored.

## Tool
mark.patch no longer fits window.rs of e45ad74f (a line beside it changed). mark.py puts the same mark by the name of the function, prepare.sh here uses it.

## Build
Only for whoever builds incrementally over many commits: SwiftPM kept an old plan (release.yaml from before the change of the base) and did not see the new file ModelPreviewMorphs.swift, the build failed with "cannot find type 'MorphTarget'". Not a fault of the branch. prepare.sh here removes the plan before each build.

## Root suite on check-carry-2 6b9228ef (stopped by the new task)
Half 0: 4962 tests, 0 failures. Half 1 was stopped before its end, with one failure until then: PortableMaterial3DTests.testABufferCountIncludesTheShadersAndEndsWithTheScene (4340640 is not greater than 4341736). Alone twice: passed both times, so it depends on what ran before it. Not tried on main. The branch does not touch Loom3D.

## 4. Counts, media-grid-zoom, main 82acdb12 against check-carry-2 7de3d2e9 (before the radius fix)
`JOBS=3 count.sh main:media-grid-zoom main:media-grid-zoom:AGAIN=1 carry:media-grid-zoom`, then steps.py. M instructions of the main thread. 10 steps moved, a moved step costs 3.05, a painted one about 12.
```
main   mean 12.678  change frames 32.360  p99 39.86  max 46.53
main+  mean 12.662  change frames 32.332  p99 39.88  max 46.51
other  mean 12.496  change frames 31.480  p99 40.17  max 52.27
change frames [2, 26, 50, 51, 74, 122, 146, 194, 218, 234]
 main  [24.5, 39.9, 46.5, 20.9, 24.4, 31.9, 37.3, 31.1, 46.5, 20.7]
 other [24.7, 40.2, 52.3, 3.8, 24.8, 32.1, 37.8, 31.3, 46.8, 21.1]
largest single step difference main+ against main 1.433
steps where other is dearest against main [(50, 5.74), (61, 5.11), (64, 4.7), (63, 4.56), (67, 4.53), (71, 4.51), (65, 4.44), (68, 4.18)]
```

## 3. Pictures, media-grid-zoom, main 82acdb12 against check-carry-2 7de3d2e9
`pair.sh media-grid-zoom - main main+ carry`: main+ equal in 240 of 240, carry equal in 240 of 240. But only 12 steps are moved (m), 227 are full because asked (a), 1 idle. So this says little about moving, and the gain will be small. Raw: shots/media-grid-zoom-7de3d2e9.txt.

Reason (traced in a debug build of the same commit): the tile's corner radius animates with its size between 8 and 2 in this scene. `Animations.flight(of:)` returns nothing for an element whose look also changes, `fly` then calls `again`, and the kept scene stays closed for the rest of the flight, because `flies` only comes back with the next change. 9 of the 10 column changes end like this. Next: carry the radius too, on check-carry-3.

## 1. Compile
- 980e8b15 (flights), debug: the Rust library compiles (`cargo build --locked --lib --features capture`), the LoomDesktop module compiles. The test target does not: `swift build --build-tests` reports 2 errors, both in SceneCarryTests.swift (lines 108 and 172), "ambiguous use of 'loom_host_redraw()'". Log: logs/compile-980e8b15.txt.
- Fix on check-carry-2: `RenderWindows.current.redraw()` in both places. Reason: the test imports CLoomHost and LoomDesktop, both have a function of this name; the one of LoomDesktop does exactly this call.
- 3d4908ee (photos) plus the same fix, debug: compiles, library and tests, no other error. No Release package is finished yet.

## 2. SceneCarryTests (debug, `LoomDesktopPackageTests.xctest LoomDesktopTests.SceneCarryTests/NAME`)
No picture differed, on neither commit. As written, 3 of 5 tests failed on both commits, only because fewer frames were moved than the test asks for: 4 failures in testAThemeOrASize..., 10 in testAZoomInterrupted..., 1 in testRowsAreReplayed.... Causes found with a throwaway trace, one commit each on check-carry-2:
- 53242832: a flight inside a row that is being recorded called `again`, which ends the kept scene. It now spoils the recording only.
- f50a95b7: a replayed row with pictures ended the kept scene, for good, because nothing opens it again before the next change. While a scene is kept such a row is painted.
- 778aa7e6: the scroll indicator that stands still for 1 s ended it. It now limits the scene in time.
- 7de3d2e9: expectations changed, pictures are compared as before. A changed size ends all flights (seen: 0 curves in that frame). A rounded clip needs a layer, and layers end the kept scene, so the rows are tested with a straight clip (25 moved frames) and with a rounded one (0). The random zooms need 60 moved frames in all 12 seeds together instead of 10 in each.
- After that all 5 tests pass, built from a tree that still held the trace; the run without it follows.
- Read from the trace, still painted in full: a text whose own box changes its size (131 of the failed moves in testAZoomInterrupted...), and a scroll during a flight with a row outside the window.

### Complete LoomDesktop suite on check-carry-2 7de3d2e9, debug, 3 processes side by side (suite.sh)
- SceneCarryTests without the trace: 5 of 5 pass.
- Shard 0: 1182 tests, 2 skipped, 1 test failed: DesktopStageTests.testATurnedPictureAndAFadeReachTheScreen. Alone twice: failed once, passed once, so it is random here. Ten runs alone, idle packages building beside it: 2 of 10 failed on check-carry-2, 2 of 10 on main 82acdb12. Not caused by the branch.
- Shard 2: 1181 tests, 0 failures. Shard 1: 1182 tests, 0 failures. Together 3545 tests. The failing test waits on the real clock while other processes run.

### Things that could break it (step 6), check-carry-2 1208697f, debug
New tests in SceneCarryTests: tap, hover (moving and still pointer), content that leaves and comes back, columns that change four times, a caret, a video. All pictures equal to painted ones. Moved frames in 6 lengths together: hover 84, still pointer 113, tap 24, content 93, columns 94, video 86. The caret: 0, its blink asks for a frame through `again` and that ends the kept scene, so equal pictures prove only the fallback there. Resize, theme and interrupted flights are in the older tests. Screen reader: not tested yet, read only: carried_frame gives up when access::is_active().

### cargo test --lib --features capture, Devkit/gpui, check-carry-2
As pushed by the author the test program aborts in stage::carry::tests::a_grid_interrupted_at_any_moment_stays_where_it_would_be_painted (every time, 3 of 3). It is the test: `alone` paints a second grid and moves the part counter of the first. Fixed with a saved counter. After that 852 passed, 0 failed, 13 ignored. a_sound_is_decoded_once... passed here.
