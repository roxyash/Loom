# apps: results, newest first

Machine: Ubuntu 24.04 x86_64, 4 cores, 16 GB. Swift 6.2.3 from the Docker image swift:6.2.3-noble (/usr copied to /opt/swift), Rust 1.100.0.


## Where this session stopped (17:20 UTC)
Newest state with all tests: check-wheel-25 486396af. Newest state in the app window: check-wheel-24 14f8bdbd. **check-wheel-26 to 30 are not touched: not compiled, not tested.** The points of STATE 22:20 and everything later are open.

| the app window | main bed25979 | check-wheel-24 |
|---|---|---|
| pictures of 240 steps, tap and no tap | | all equal to main, byte for byte |
| tap: instructions of the main thread per step | 16.079 M | **4.500 M (-72 %)**, 174 steps moved |
| no tap | 14.418 M | **3.318 M (-77 %)**, 175 moved |
| dearest frame, tap / no tap | 52.02 / 47.52 M | 53.75 / 49.04 M, **dearer than main** |

Open: the dearest frame; a gpui test that fails on 22 and 25; two tests with 1 moved step; the row fix 486396af and the line `awaitsAnimation` that no test on this base notices; a window that closes during a flight has no test (read only). One play of each count, main twice. All numbers are instructions, no times.

## check-wheel-25 486396af (check-wheel-24 plus the missing row)
- Compiles, host library, all Swift sources and all tests, debug, no fix needed.
- testRowsWithATransitionThatAWheelBuildsDuringAZoomEnterInTheSameStep brought over (branch check-apps-4, 02000383), it builds on bed25979: both cases equal, 22 of 32 moved. **Without the fix it passes too, the same numbers: on this base it does not reach the fault.** The switch asks `endsOutside` of the row again, as before 486396af.
- Smaller tests of the same kind do not reach it either (scripts/wrapped-rows-test.patch, not pushed as code): rows that are wrappers (`if n >= 0 { tile }`, and an `if` in an `if`), list at the top with wheel -24, -40, -60, then scrolled 300, 500 and 900 first, 3 to 5 and 5 to 3 columns, wheel -40, -60 and +60. 16 cases, 14 to 25 of 32 steps moved, every picture equal with and without the fix. So I can not prove the fix on bed25979, it is only proven on the newer main (verify-base). It was not checked that the two answers of the switch ever differ in these plays.
- testAZoomThatAClickStartsBetweenTwoFramesMovesFromItsSecondFrameOn: 5 moved in all three cases. **Without `runtime.awaitsAnimation` in `awaitsFlights` it passes too, also 5 in the two cases with views (4 were expected).** So this test does not notice that line. (My own try of the same line on check-wheel-5 gained nothing in the tests either.)
- SceneCarryTests, every step, own processes: **no picture differs**, 42 of 44 pass. The two that fail move too few steps: testATextOfAnotherSizeInAPressedTileIsShown 1/6, testAPartOfAPressedTileThatLeftTheWindowDoesNotFlyOnWhenItComesBack 1/24.
- `cargo test --lib --locked --features capture`: 870 passed, **1 failed** (a_part_in_place_is_painted_between_the_shapes_that_fly, as on check-wheel-22), 13 ignored.
- **Complete LoomDesktop suite: 3543 tests without SceneCarryTests, 2 skipped, 0 failed.**
- LoomCore: all 4062 tests of the root target LoomTests (it holds the runtime tests), 2 skipped, 0 failed. The other root targets were not run.

## check-wheel-24 14f8bdbd
- Compiles, host library, all Swift sources and all tests, debug, no fix needed.
- The two new tests first, every step (scripts/carrytests.sh, "differs 0" means every picture equal):
```
0 testAZoomThatAClickStartsBetweenTwoFramesMovesFromItsSecondFrameOn | differs 0 few 0 photo 0 all 0 | in 3.058 
0 testPhotosThatArriveAfterAWheelBroughtTheirTilesInAreShown | differs 0 few 0 photo 0 all 0 | in 15.822 
C moved 5 of 12, wanted 5: alone
C moved 5 of 12, wanted 5: in a view
C moved 5 of 12, wanted 5: beside a view
C moved 29 of 38, wanted 16: the old size first
C moved 29 of 38, wanted 16: the new size first
```
- The rest of the tests ran on check-wheel-25, one Swift line later.
- **The app window against main: both plays 240 of 240 equal, byte for byte. Moved: 174 with a tap (170 before), 175 without (170 before).**

| variant | | mean of 240 | median | p95 | p99 | max | moved | full |
|---|---|---|---|---|---|---|---|---|
| tap | main | 16.079 | 17.94 | 22.08 | 47.64 | 52.02 | 0 | 200 |
| | check-wheel-21 | 4.744 | 2.98 | 18.44 | 40.44 | 53.49 | 170 | 30 |
| | **check-wheel-24** | **4.500 (-72 % against main)** | 2.99 | 17.07 | 42.31 | **53.75** | 174 | 26 |
| without a tap | main | 14.418 | 17.18 | 20.98 | 44.66 | 47.52 | 0 | 185 |
| | check-wheel-21 | 3.577 | 2.50 | 16.78 | 37.72 | 45.61 | 170 | 15 |
| | **check-wheel-24** | **3.318 (-77 %)** | 2.48 | 5.45 | 38.00 | **49.04** | 175 | 10 |

With a tap, main / check-wheel-21 / check-wheel-24:

| zoom | press 1 | press 2 | press 3 | change frame | frame after it | next one |
|---|---|---|---|---|---|---|
| 1 | 10.4 / 10.5 / 10.5 | 10.5 / 10.7 / 10.6 | 9.1 / 9.1 / 9.1 | 50.2 / 46.2 / 52.2 | **52.0 / 53.5 / 53.7** | 19.3 / 4.5 / 4.5 |
| 2 | 16.9 / 17.0 / 17.0 | 17.1 / 17.1 / 17.3 | 16.9 / 17.0 / 17.2 | 47.6 / 40.4 / 42.3 | 23.3 / 24.7 / 5.7 | 22.4 / 5.2 / 3.0 |
| 3 | 11.4 / 11.3 / 11.5 | 10.9 / 10.8 / 10.9 | 10.9 / 10.9 / 10.9 | 37.4 / 31.3 / 33.0 | 17.3 / 18.5 / 4.3 | 17.0 / 4.1 / 2.3 |
| 4 | 16.9 / 17.0 / 17.0 | 17.0 / 17.3 / 17.1 | 17.0 / 17.1 / 17.1 | 46.5 / 39.3 / 41.3 | 23.1 / 24.5 / 5.6 | 22.4 / 5.1 / 3.0 |
| 5 | 11.3 / 11.3 / 11.3 | 10.8 / 10.8 / 10.9 | 10.8 / 10.9 / 10.9 | 37.2 / 31.4 / 33.0 | 17.2 / 18.4 / 4.5 | 17.0 / 4.0 / 2.3 |

In zoom 2 to 5 the frame after the change is moved now. **In the first zoom it is still painted in full, and it stays the dearest frame, above main: 53.75 against 52.02 with a tap. Without a tap the max went up to 49.04, above the 47.52 of main.** The picture tool marks that step with "a", so a frame was asked for. It is the step in which the photos in the new size arrive for the first time, in the later zooms they are there already. So the guess of the author fits, but who asks was not traced.

## check-wheel-22 a2d9be31
- Compiles, debug with all tests, no fix needed.
- **`is_alone`: the author is right as far as it was tried.** My test testAPhotoThatIsStillAwaitedWhenAWheelBringsItsTileInIsShown (branch check-apps-3, 82d00c56): photos held back from the start, zoom from 5 to 3 columns, wheel -8, -14, -30 in steps 7 to 13, the old and the new size arrive at steps 9/13, 12/18, 15/16 and 20/24 in both orders, 24 cases, every step from two before the first arrival to four after the second. **Every picture is equal.** Each case also differs from the play without photos, so the photos are really shown.
- Two new tests move far fewer steps than calculated, no picture differs:

| test | with the code as it is | with the piece taken out |
|---|---|---|
| testATextOfAnotherSizeInAPressedTileIsShown | **1 of 48 moved**, 6 wanted | without `is_still`: 30 of 48 moved **and every picture is equal** |
| testAPartOfAPressedTileThatLeftTheWindowDoesNotFlyOnWhenItComesBack | **1 of 51 moved**, 24 wanted | without the halt in `cull()`: 1 of 51, the same |

So in the first one `is_still` refuses 29 steps that would have been right, and the second one says nothing about `cull()` as long as something else ends the kept scene. SceneCarryTests, every step (with my test, 41): **no picture differs**, 39 pass, only these two fail.

**`cargo test --lib --locked --features capture` fails on the untouched a2d9be31: 869 passed, 1 failed, 13 ignored.** a_part_in_place_is_painted_between_the_shapes_that_fly, carry.rs:1504, fails alone too (3 of 3 runs, one of them on the clean tree):
```
assert_eq!(pictures(&carried), pictures(&painted))
  left: [3, 0, 1, 2]   right: [4, 0, 1, 2]
```
`pictures` compares `draw.data.id`. The other three photos agree in place and id, `assert_same` and the groups pass before it. Only the first photo has another id in the painted scene, one higher, so its `RenderImage` was made anew between the two. Read, not proven: that would be a flaw of the comparison (ids in place of pixels), not a wrong photo. It has to be decided before this test can prove the photos behind a gap: with the switch `gapphotos` it fails too, but it fails anyway.
With the switch `still`, a_shape_in_place_that_cannot_be_moved_ends_the_kept_scene fails as it should.

## check-wheel-21 b51c5128
- **Compiles: host library, all Swift sources and all tests, debug. No fix needed.**
- SceneCarryTests, every step, each in its own process: **no picture differs.** 37 of 38 pass, the one that fails is the known 13 of 14 with wheel -30.
- **Moved steps against check-wheel-20: the same in all 88 cases that count them.**
- AnimationTests: 121 run, 0 failed, testAKeptLookIsTheOneOfThatFrameInEveryKindOfMotion alone too.
- `cargo test --lib --locked --features capture`: 869 passed, 0 failed, 13 ignored.
- **The app window against main: both plays 240 of 240 equal, byte for byte**, 170 steps moved in both, 30 (tap) and 15 painted in full, as on check-wheel-18.
- Counts, main thread, million instructions per step:

| variant | | mean of 240 | median | p95 | p99 | max |
|---|---|---|---|---|---|---|
| tap | main | 16.079 | 17.94 | 22.08 | 47.64 | 52.02 |
| | check-wheel-18 | 4.859 | 3.05 | 18.70 | 43.59 | 53.75 |
| | **check-wheel-21** | **4.744 (-70 % against main)** | 2.98 | 18.44 | 40.44 | **53.49** |
| without a tap | main | 14.418 | 17.18 | 20.98 | 44.66 | 47.52 |
| | check-wheel-18 | 3.685 | 2.56 | 16.68 | 40.85 | 45.70 |
| | **check-wheel-21** | **3.577 (-75 %)** | 2.50 | 16.78 | 37.72 | 45.61 |

The change frame of the five zooms with a tap, main / 18 / 21: 50.2 / 47.6 / 46.2, 47.6 / 43.6 / 40.4, 37.4 / 33.8 / 31.3, 46.5 / 42.5 / 39.3, 37.2 / 33.9 / 31.4. The frame after it: 52.0 / 53.8 / 53.5, 23.3 / 25.0 / 24.7, 17.3 / 18.7 / 18.5, 23.1 / 24.8 / 24.5, 17.2 / 18.7 / 18.4. **So the frame after the change is still 1.2 to 1.5 dearer than on main, and it is the dearest frame of the play (53.49 against 52.02).**
- Complete suite, 3543 tests without SceneCarryTests: 2 skipped, 1 failing: FieldSpellingTests.testVisibleMarksFollowChangesOutsideTheVisibleLines (["teh", "wrold"] in place of ["wrold"]). Its class passes 3 of 3 times alone on check-wheel-18 and 21, and it passed in the suites of check-wheel-10 and 18. Not run on main. TabGroupTests, that failed once on check-wheel-18, passes here.

## check-wheel-20 dc387e29
- **Compiles: host library, all Swift sources and all tests, debug. No fix needed.**
- `cargo test --lib --locked --features capture`: 869 passed, 0 failed, 13 ignored. QuietPointerTests: 11 of 11 pass.
- **SceneCarryTests, every step, each in its own process: no picture differs. 37 of 38 pass.** The one that fails: testAWheelDuringAZoomMovesTheKeptScene, wheel -30, 13 moved steps, 14 are wanted.
- The app window, the counts and the complete suite were run on check-wheel-18, not on this one.

Seen moved steps:
| test | seen | wanted |
|---|---|---|
| testAWheelDuringAZoomAsksForThePhotosOfTheTilesItKeepsInside, wheel -8, -14, -30 | 31, 31, 30 of 38 | 16 |
| testAWheelDuringAZoomMovesTheKeptScene, wheel -6, -14 with a change, -30 | 16, 23, **13** of 32 | 16, 23, 14 |
| testAPointerThatOnlyChangesTheCursorDuringAZoomAsksForNoFrame, wheel, move | 8, 8 of 14 | 8 |

Which steps of testAWheelDuringAZoomMovesTheKeptScene are painted in full (trace, scripts/trace20.sh, last step count): all three 0 to 3 (start and the beginning of the zoom). wheel -6 nothing else. wheel -14: 9, and 12 and 13 (the second zoom). wheel -30: 7, 9 and 10. Steps 6 and 7 after the first wheel are moved now (the cursor asks for no frame). **The missing one is step 7 of wheel -30: `passes` refuses because the content height of the list changes there from 926 to 894.** Step 9 is 894 to 862, step 10 is 862 to 830, and step 9 of wheel -14 is 926 to 894. So 13 is right for the condition as it stands, 14 did not count step 7.

### Taken out one by one (scripts/mut20.py, mutrun20.sh, all steps)
| taken out | the Swift tests | Rust, `stage::` (251 tests) |
|---|---|---|
| the ancestor clip that is kept (`clip` in late.rs, the whole view in its place) | the two wheel tests: same numbers, all equal, **not noticed** | **not noticed** |
| the place in the order (`seat`, the end in its place) | photos of the kept tiles: differs after step 11 (-8), 10 (-14), 9 (-30) | a_part_that_is_painted_again_keeps_its_place fails |
| `is_alone` | same numbers, all equal, **not noticed** | **not noticed** |
| the photo asked for in the same step | differs after step 10 (-8), 9 (-14), 8 (-30) | Swift only |
| `showsCursor` | the cursor test fails, 6 moved, 8 wanted, wheel and move | Swift only |

## check-wheel-18 6f11c377
- Compiles, debug with all tests, no fix needed.
- **The press fade is solved.** Every step equal, and all four press tests reach their old wanted numbers now (the seen ones follow with the switches): testATapDuringAZoomIsShown 4, testAZoomIsKeptAgainAfterATap 24, testAZoomBesideAViewThatCannotBeKeptIsPaintedUntilItCan 24, testAZoomThatStartsWithATapInAViewIsKept 18. On check-wheel-15 they were 2, 5, 5 and 0.
- testAPressedTileFadesBetweenTheShapesThatFlyOverAndUnderIt passes, every step equal, 24 wanted.
- testAPictureThatIsNotDrawnOutsideTheWindowIsShownWhenItFliesIn passes with all 8 contents, Scene3D moves its 8 steps.
- All SceneCarryTests, every step, each in its own process: **37 of 37 pass, no picture differs.** `cargo test --lib --locked --features capture`: 868 passed; 0 failed; 13 ignored.
- Running: the switches, the complete suite (with the tests of Scene3D and Loom3D), the app window.

### The pieces of the press fade (5e435b8d) taken out one by one (scripts/mut18.py, mutrun18b.sh, all steps)
Five Swift tests: the pressed tile (2 cases) and the four press tests. Seen moved steps with the code as it is: pressed tile 28 and 28 of 46, tap 11 of 32 twice, kept again after a tap 28 of 46, tap in a view 22 of 36, pressed beside a view 28 of 46, blended 26 of 46.

| taken out | the five Swift tests | Rust, `stage::` (250 tests) |
|---|---|---|
| the gap that is not filled when its parent flies | all pass, same numbers | fails: a_part_in_place_is_painted_between_the_shapes_that_fly |
| the check that the painted shapes are still (`is_still`) | all pass, same numbers | **not noticed** |
| the photos behind a gap that move on by `painted` | all pass, same numbers | **not noticed** |
| `cull()` that halts in place | all pass, same numbers | Swift only, **not noticed** |
| `isRepeating` | all pass, same numbers | Swift only, **not noticed** |

## check-wheel-16 06ad1ba8
### What flies in starts its own clock
testAPictureThatIsNotDrawnOutsideTheWindowIsShownWhenItFliesIn, 8 contents, steps 14 to 30:
- **With the fix: every picture is equal**, VoiceBlob, Slider and the new keyframes of a child too. The test still fails, only because Scene3D moves 0 steps (8 wanted).
- **Without it** (`paintLate` leaves both times alone): exactly these three differ, VoiceBlob after step 21, Slider after step 23, the keyframes after step 22. So all three prove the fix; two painted runs of VoiceBlob and Slider are equal (below).

## check-wheel-15 ffe6a0de (sources of check-wheel-14 3c82bbc4)
SceneCarryTests, every step, stricter painted run: 37 tests, 31 pass, 6 fail. Wrong pictures only for VoiceBlob and Slider. Too few: tap 2/4 twice, kept again after a tap 5/24, pressed beside a view 5/24, tap starts the zoom in a view 0/18 (press fade), rounded list 0/12, Scene3D 0/8. `cargo test --lib --locked --features capture`: 867 passed, 0 failed, 13 ignored.

**Two painted runs of VoiceBlob and of Slider are equal in every step 14 to 30** (as are the other five contents; switch CARRY_BOTH in scripts/mut15.py). So the two wrong pictures are real faults and both contents prove the fix of check-wheel-16. In a third and fourth run, with the stricter painted run, they differ again after the same steps:
- VoiceBlob after step 21: 71 of 307200 pixels, x 201 to 271, y 639 (the lowest line of the picture of 480 x 640, where it comes in), largest step 25.
- Slider after step 23: 767 pixels, x 16 to 74, y 627 to 639, largest step 203: the moved picture shows more played length.
Pictures: logs/check-wheel-15.

### Fix by fix (all steps, scripts/mutrun15.sh)
| taken out | tests | result |
|---|---|---|
| the look at the items of the last frame in `is_movable` | testAZoomUnderABlurredBarIsKeptOnceTheBarIsGone | fails: 0 moved, 20 wanted. **With the code as it is 26 of 46 steps are moved** |
| `!self.was_lost` | the same, testACarriedZoomLooksLikeAPaintedOne | **pass, the same 26 and 16 moved steps: no Swift test that was run notices it.** The Rust test a_frame_after_one_that_cannot_be_moved_is_not_kept fails without it, and without the look at the items too |
| every redraw counts as an arrival | Rust, desktop:: | 3 fail: a_flight_carries_the_finished_scene_until_it_lands_or_a_frame_is_asked_for, a_photo_answers_for_no_redraw_of_a_later_frame, a_redraw_beside_a_photo_that_arrives_paints_the_frame |
| `movesPlaces` | the same two and testAThemeOrASizeThatChangesDuringAZoomIsShown | **pass, the same numbers: none of them notices it** |
| every redraw counts as an arrival | testAChangeThatComesWithNewPhotosIsShown | fails for the right reason: "no photo", "a tile", "theme" differ after step 8, "another photo" is equal |
| the same | testAChangeInAnotherViewThatComesWithPhotosIsShown | fails: both cases differ after step 8. The narrower turn is not needed any more |

With the code as it is: "no photo" moves 14 of 26 now.

### Why wheel -14 and wheel -30 lose steps 9 and 10
**Not because a row comes near.** In step 9 (both) and step 10 (-30) `passes` refuses because the content size of the list is another one after `relayout()` (`scroll.contentSize == content` is false, the offset is the same). No new rows, no kept photo near the window (trace: newRows 0, rowsOutside true, photosOutside true in the steps before). So the wheel makes the lazy grid build rows, its estimated height changes, and the frame is painted in full. If the height below the window does not matter for the picture (no scroll bar shown, or the bar is painted alone anyway), these three steps could be moved. That is read, not tried. Trace: logs/check-wheel-15/wheel-trace.txt.

## check-wheel-13 4e6ab970 (contains 11 and 12)
SceneCarryTests: 36 tests, 29 pass, 7 fail. gpui: 866 passed, 0 failed, 13 ignored.

**testAPictureThatIsNotDrawnOutsideTheWindowIsShownWhenItFliesIn shows two wrong pictures, with the fix d16ecb54 in place:** `VoiceBlob(level: 0.5, animated: true)` differs after step 21, `Slider(0.5, ..., lineWidth: 8).linear([:]).playback(["duration": 1])` differs after step 23. `Scene3D` moves 0 of 8 steps. The other four contents are equal and move enough. One run so far. Still open: whether two painted runs of these two contents are equal, that check follows.

The same two contents differ in a second run of another build (after step 21 and 23 again).

### Fix by fix on check-wheel-13 (scripts/mut13.py, mutrun13.sh, all steps; logs/check-wheel-13/without-fix)
| taken out | test | result | moved steps with the fix |
|---|---|---|---|
| 94eee3d2, `forget` for `dropMotions` | testAPartOfATileThatLeftTheWindowFliesWhenAWheelBringsTheTileBack | fails, 4 of 4 cases, first step after the turn | 18, 12, 24, 18 (10 wanted) |
| 94eee3d2, no `dropLeft` in the moved step | the same | fails, both cases with `picks`; the two without stay equal | the same |
| d16ecb54, `shows` | testAPictureThatIsNotDrawnOutsideTheWindowIsShownWhenItFliesIn | all 7 contents differ (after step 21, 22 or 23). With the fix VoiceBlob and Slider still differ | 14 for the four that pass, Scene3D 0 |
| 07759990, `snaps: false` | testRowsThatOnlyFillTheirBackgroundStayInsideARoundedList | **no answer: 0 of 32 steps move, with and without it** | 0, 12 wanted |
| 34ec8498, Swift half | testRowsWithPicturesThatStandBesideAFlightAreShown | fails now, 0 replays against 66 | 16 and 14 (11 wanted) |
| a redraw in the same step after an awaited photo counts as an arrival too | testAChangeThatComesWithNewPhotosIsShown | fails for the right reason: "no photo", "a tile" and "theme" differ after step 8 ("another photo" stays equal) | 14, 3, 14, 14 |
| the same | testAChangeInAnotherViewThatComesWithPhotosIsShown | fails: "change first false" differs after step 8 ("true" stays equal) | 14, 14 |

Why the list with round corners moves nothing: round corners are a layer, and the first shape painted in a layer ends the kept scene (`Stage::add`, `is_layered`, stage.rs:486). So no list with round corners is ever moved, and 07759990 is never asked on this way.

### The wheel during a zoom, which steps are painted in full (trace, last step count)
- All three: 0 to 3 (start, the zoom begins at 2), 6 and 7 (the first wheel asks for a redraw, the frame after it is asked for too). After step 19 the zoom has landed.
- wheel -14: also step 9, and 12 and 13 (the second zoom). wheel -30: also steps 9 and 10.
- Steps 9 and 10 are not asked for by anybody and nothing ends the kept scene: `carried` gives no answer, so a condition refuses the frame. Which one (new row nearer than 60, kept photo, rows let go) is being traced on check-wheel-15. Until then the numbers 21 and 12 are not confirmed.

## Step 3: the zoom inside an app window, pictures (check-wheel-10 c888aafc against main bed25979, Release, `LOOM_HOST_AVX2=0`)
The app (scripts/appbench.py, throwaway in both trees): `DesktopStage` with two `LoomView`s in a window of 1800 x 1360. On top a `TextField` that has the focus and a blinking caret, below it a grid of 2000 tiles with photos from a `LoomImageSource` that arrive one step after they are asked for. A zoom between 10 and 14 columns, 0.3 s, every 48 steps, 240 steps at 1/120 s. It is played by the bench, so the picture and count tools work on it.
- **LOOM_APP=1, a tap on a tile starts the zoom:** main against itself 240 of 240 equal. **check-wheel-10 against main: 240 of 240 equal, byte for byte.** 53 steps moved, 147 painted in full, 40 without a frame (main: 200 painted, 40 without). The first 24 frames after the finger is up are full because of the press fade (see check-wheel-5, b), so only 10 or 11 of about 36 frames of a zoom are moved.
- **LOOM_APP=2, the same zoom without a tap** (the state is set from the program, as a key or a button in another view would): 170 steps moved, 15 painted in full (3 for each of the 5 zooms), 55 without a frame. **check-wheel-10 against main: 240 of 240 equal, byte for byte** (142 different pictures; one was looked at: flying photo tiles with their labels, the field and its caret).
Command: `scripts/app10.sh` (tools/pair.sh media-grid-zoom - w10:LOOM_APP=1 w10:LOOM_APP=2). Logs: logs/app.

**check-wheel-14 3c82bbc4 against main, the same two plays** (check-wheel-15 has the same sources, only other tests): tap equal in 240 of 240, kinds {'i': 40, 'a': 142, 'm': 53, 'c': 5}; without a tap equal in 240 of 240, kinds {'i': 55, 'a': 10, 'm': 170, 'c': 5} (m moved, a full because asked, c full because the kept scene could not, i no frame). Beside the 53 and 170 moved steps of check-wheel-10.

**check-wheel-18 6f11c377 against main, both plays: 240 of 240 equal, byte for byte.**

| variant | moved | painted in full | no frame |
|---|---|---|---|
| tap, check-wheel-10 | 53 | 147 | 40 |
| **tap, check-wheel-18** | **170** | 30 | 40 |
| without a tap, check-wheel-10 and 18 | 170 | 15 | 55 |

The 30 full steps with a tap: per zoom the press (3 steps before the finger is up), the two frames at the start and the one at the end.

## Step 4: the same app, instructions of the main thread, tap variant (check-wheel-10 against main)
Command: `JOBS=2 tools/count.sh main:media-grid-zoom:LOOM_APP=1 w10:media-grid-zoom:LOOM_APP=1` (callgrind, user instructions, million per step, all 240 steps, one play each, `LP_NO_RAST=1`). Raw: logs/app/frames-tap-*.json.

| | mean of 240 | median | p95 | p99 | max | painted steps | moved steps |
|---|---|---|---|---|---|---|---|
| main bed25979 | 16.08 | 17.94 | 22.08 | 47.64 | 52.02 | 200, mean 19.29 | 0 |
| check-wheel-10 | **12.76 (-21 %)** | 17.20 | 22.15 | 43.66 | 52.16 | 147, mean 19.77 | 53, mean **2.86** |

A moved step costs about a seventh of a painted one. The change frames (max) cost the same as on main within 0.3 %. 

The variant without a tap, `scripts/cg2.sh` (LOOM_APP=2), main counted twice:

| | mean of 240 | median | p95 | p99 | max | painted steps | moved steps |
|---|---|---|---|---|---|---|---|
| main bed25979 | 14.418 | 17.18 | 20.98 | 44.66 | 47.52 | 185, mean 18.68 | 0 |
| main again | 14.426 | 17.21 | 21.07 | 44.66 | 47.52 | 185, mean 18.69 | 0 |
| check-wheel-10 | **3.691 (-74 %)** | 2.56 | 16.84 | 40.91 | 45.62 | 15, mean 26.89 | 170, mean **2.81** |

The scatter of main is 0.06 % of the mean. The ten dearest steps of main: 34.23 on main, 29.43 on check-wheel-10. The first frame of a zoom costs 47.5 on main and 44.7 here, the second 44.7 and 45.6.

check-wheel-14 3c82bbc4 (scripts/cg3.sh): tap 12.655 mean, 43.47 p99, 52.00 max, 53 moved; without a tap 3.679 mean, 40.78 p99, 45.54 max, 170 moved.

**With the press fade, check-wheel-18 6f11c377, beside main and check-wheel-10 (scripts/app18.sh):**

| variant | | mean of 240 | median | p95 | p99 | max | moved |
|---|---|---|---|---|---|---|---|
| tap | main | 16.079 | 17.94 | 22.08 | 47.64 | 52.02 | 0 |
| | check-wheel-10 | 12.755 | 17.20 | 22.15 | 43.66 | 52.16 | 53 |
| | **check-wheel-18** | **4.859 (-70 %)** | 3.05 | 18.70 | 43.59 | **53.75** | 170, mean 3.13 |
| without a tap | main | 14.418 | 17.18 | 20.98 | 44.66 | 47.52 | 0 |
| | check-wheel-18 | **3.685 (-74 %)** | 2.56 | 16.68 | 40.85 | 45.70 | 170, mean 2.81 |

One number is worse than main: the dearest single frame with a tap, 53.75 against 52.02 (+3.3 %; check-wheel-10 had 52.16).

**Which frame is the dearest one with a tap (53.75)?** Step 6, the frame right after the first change frame, not the press. The finger goes up at step 48z+5, that step is the change frame. Million instructions:

| zoom | press frames (3) | | change frame | | | frame after it | | |
|---|---|---|---|---|---|---|---|---|
| | main | wheel-18 | main | wheel-10 | wheel-18 | main | wheel-10 | wheel-18 |
| 1 | 9.1 to 10.5 | 9.2 to 10.6 | 50.2 | 47.6 | 47.6 | 52.0 | 52.2 | **53.8** |
| 2 | 16.9 to 17.1 | 17.0 to 17.1 | 47.6 | 43.7 | 43.6 | 23.3 | 23.3 | 25.0 |
| 3 | 10.9 to 11.4 | 10.9 to 11.3 | 37.4 | 33.9 | 33.8 | 17.3 | 17.3 | 18.7 |
| 4 | 16.9 to 17.0 | 17.0 to 17.3 | 46.5 | 42.7 | 42.5 | 23.1 | 23.2 | 24.8 |
| 5 | 10.8 to 11.3 | 10.8 to 11.3 | 37.2 | 33.9 | 33.9 | 17.2 | 17.3 | 18.7 |

So the change frame is 5 to 9 % cheaper than on main in every zoom, the frame after it 1.4 to 1.8 dearer in every zoom. On check-wheel-10 that second frame cost the same as on main: there it was not kept yet because of the press fade, on 18 it is. The first zoom is the dear one because its photos are asked for and arrive for the first time.

## Step 5: what it costs where nothing flies (check-wheel-14 3c82bbc4 against main bed25979)
`scripts/cg3.sh`: tools/count.sh, main thread, million user instructions per step, all 240 steps, main twice. Not 3ebe28bb and e45ad74f as first asked, because newer states replaced them.

| scene | | mean | median | p95 | p99 | max |
|---|---|---|---|---|---|---|
| chat-fling-live | main | 8.225 | 7.471 | 15.61 | 29.29 | 136.65 |
| | main again | 8.228 | 7.487 | 15.61 | 29.30 | 136.67 |
| | check-wheel-14 | 8.231 | 7.487 | 15.61 | 29.18 | 136.68 |
| search-typing | main | 9.918 | 7.545 | 30.04 | 45.57 | 51.86 |
| | main again | 9.918 | 7.545 | 30.04 | 45.57 | 51.85 |
| | check-wheel-14 | 9.918 | 7.560 | 30.00 | 45.46 | 51.66 |

search-typing: the same mean, p99 and max a little lower. chat-fling-live: the mean is 0.003 to 0.006 above the two plays of main (0.04 to 0.07 %), the two plays of main are 0.003 apart. So strictly it is a hair above the scatter, p99 is lower. No step is moved in either scene. The later press fade (check-wheel-18) is not in these numbers.

## Step 6: complete LoomDesktop suite on check-wheel-18
3543 tests without SceneCarryTests, 2 processes side by side: 2 skipped, 1 failing: TabGroupTests.testTheMarkerHasTheLookOfTheMac, line 499, 0.6095 against 0.6308 with 0.001 allowed. Alone it passes 3 of 3 times on check-wheel-10, 18 and 20 each, its whole class passes on 10 and 18, and in the suite of check-wheel-10 it passed. The line compares two values that are read one after the other from a running animation, so a loaded machine is the likely cause. Not proven, and not run on main. ZoneDataTests pass with the program beside the bundle.

## Step 6: complete LoomDesktop suite on check-wheel-10
3543 tests without SceneCarryTests (scripts/suite2.sh, 2 processes side by side, other builds beside them): 2 skipped, 1 failing: ZoneDataTests.testTheProgramUsesTheFilesUnlessTheUserNamesAFolder. **That is my copy of the bundle**: the test starts the program `LoomDesktop` beside the bundle and I had not copied it. In the build folder, where the program is, it passes (run on check-wheel-13). DesktopStageTests.testATurnedPictureAndAFadeReachTheScreen passed.

## check-wheel-10 c888aafc
- Compiles, debug with all tests, and Release. `cargo test --lib --locked --features capture`: 866 passed, 0 failed, 13 ignored.
- SceneCarryTests, every step, own processes, once: **no picture differs.** 36 tests: 28 pass, 8 fail, only for too few moved steps: the 7 of check-wheel-9 with the same numbers, and testAChangeThatComesWithNewPhotosIsShown, case "no photo" 3/8. testAChangeInAnotherViewThatComesWithPhotosIsShown passes.
- The rule turned round (every redraw counts as an arrival): both tests fail, but **not for the reason that is asked, so this proves nothing**: the painted run forces its frames with the same redraw, with this rule it moves too, both runs are equal and the difference is 0 moved steps. A narrower turn (a redraw in the same step after an awaited photo counts as an arrival too) follows on check-wheel-13.
- Logs: logs/check-wheel-10.

## check-wheel-9 34ec8498
### 1. Compile and tests
- Compiles, debug with all tests, no fix needed. `cargo test --lib --locked --features capture`: 864 passed, 0 failed, 13 ignored.
- SceneCarryTests, every step, each test in its own process, once: **no picture differs.** 34 tests: 27 pass, 7 fail, only for too few moved steps: tap 2/4 twice, kept again after a tap 5/24, pressed beside a view 5/24, tap starts the zoom in a view 0/18 (these four are the press fade), size 3/4, wheel 21/22 and 12/14, rounded list 0/8. testTheClockMovesOnInACarriedFrame passes now.
- Logs: logs/check-wheel-9.

### 2. Fix by fix (scripts/mut9.py, mutrun9.sh, all steps)
| taken out | test | result |
|---|---|---|
| fec50f78: layers may be painted alone | testWhatWaitsInALayerComesInWithTheLayer | fails: opacity(0.5) differs after step 21. blur(4) stays equal, 14 of 42 moved, so the blur case does not reach the fault |
| 34ec8498, Swift: a row with any picture is painted afresh while the carry is open | testRowsWithPicturesThatStandBesideAFlightAreShown | **passes, also the new count of replays: the test does not notice this half of the fix** |
| 34ec8498, Rust: the photos do not come along with a replayed row | the same | fails: 0 moved steps, 11 wanted (pictures stay equal, the scene is painted in full) |
| fec50f78, Rust | what_waits_in_a_layer_is_not_painted_alone | fails |
| 34ec8498, Rust | a_replayed_row_brings_its_photos_into_a_carried_scene | fails |
| `isFlying(above:)` in `newRowsStayOutside` | testRowsThatAWheelBuildsWhileTheirListFliesAreShown | fails: wheel -12 after step 13, -15 after 11, -18 after 12. So it is still needed |

## check-wheel-8 1ad30384
### 1. The wheel over a flying list
- Compiles, debug with all tests, no fix needed.
- testRowsThatAWheelBuildsWhileTheirListFliesAreShown, wheel -12, -15, -18, steps 4 to 24: **passes, every picture is equal** (on check-wheel-6 it differed after step 8 with all three).

### 2. The same test with `meetRows` as on check-wheel-7
Fails with all three wheels after step 8 (switch by scripts/mut8.py, same build). With the fix it passes and moves 13, 13 and 12 of 26 steps, 6 wanted. So the test reaches its fault.

## check-wheel-6 3dedac93
### a. Compile and gpui tests
- Host library, all Swift sources and all tests of Devkit/desktop, debug: compile, no fix needed.
- `cargo test --lib --locked --features capture`, Devkit/gpui: 862 passed, 0 failed, 13 ignored. Log: logs/cargo-test-check-wheel-6.txt.
- bf840c88 of check-wheel-5 ("a view that is not painted alone ends a flight", one line in `Painter.media`) is not in check-wheel-6 (it starts at 3c5e2889). Read only: is that on purpose?

### SceneCarryTests on 3dedac93, debug, each test in its own process, three side by side
33 tests: 25 pass, 8 fail. **One test shows a wrong picture: testRowsThatAWheelBuildsWhileTheirListFliesAreShown, wheel -12, -15 and -18, each after step 8, the same in 4 of 4 runs.** check-wheel-8 has a fix for it.
Only too few moved steps, no picture differs: tap 2/4 twice, kept again after a tap 5/24, pressed beside a view 5/24, tap starts the zoom in a view 0/18 (all the press fade), size 3/4, wheel -14 with a change 21/22, wheel -30 12/14, and testRowsThatOnlyFillTheirBackgroundStayInsideARoundedList **0/8**: nothing is moved there at all.
Logs: logs/scenecarry-check-wheel-6.

### b. Does each new test fail without its fix?
Command: scripts/mut.py puts a switch into the sources (one build, CARRY_MUT=NAME takes one fix out), scripts/mutrun.sh runs the tests, all steps. Logs: logs/without-fix.

| fix taken out | test | without the fix |
|---|---|---|
| 93862916, `isFlying(above:)` in `newRowsStayOutside` | testRowsThatAWheelBuildsWhileTheirListFliesAreShown | **no answer: the picture differs after step 8 with all three wheels, with and without the fix** (corrected, see below) |
| 355ed6b5, `isLate` in place of `isResuming` | testPhotosAreAskedForInTheSameStepAsInAPaintedZoom | fails, 3 to 5 after step 12, 2 to 5 after step 13 (5 to 3 stays equal) |
| b21ce334, `keptPhotosStayOutside` | testAWheelDuringAZoomAsksForThePhotosOfTheTilesItKeepsInside | fails, wheel -8 after step 10, wheel -30 after step 11 (-14 stays equal) |
| 1a74974d, the release in `Carry::close` | nothing_of_a_flight_is_held_after_it_landed (Rust) | fails |
| **94eee3d2**, `dropLeft` in every moved step and `dropMotions` in place of `forget` | testAPartOfATileThatLeftTheWindowFliesWhenTheTileComesBack | **passes, all four turns: it does not test its fix here** |
| **d16ecb54**, `shows` and the rest before keyframe masks | testAPictureThatWaitsOutsideTheWindowIsShownWhenItComesIn | **passes, all seven contents: it does not test its fix here** |

Why the last two pass, counted (moved steps of the longest run of each case):
- testAPictureThatWaitsOutsideTheWindowIsShownWhenItComesIn moves **0 of 24 steps with every one of the 7 contents**, with and without the fix. It asks for `carried: 0`. So it only compares painted frames with painted frames and can not reach the fault.
- testAPartOfATileThatLeftTheWindowFliesWhenTheTileComesBack moves 22 of 30, 26 of 34, 30 of 38, 34 of 42 steps, the same with and without the fix. Here the kept scene is used, but the place where the fault would show is not reached.

## 7. Lifetime, and the tests with views repeated with a photo that is really shown (check-apps-2, on 62e6fad5)
check-apps-2: 7f8f4aa0 makes the photo of `play` after the text is prepared. The commit after it adds two tests. No expectation was changed.
- The 7 tests with views, every step compared: **no picture differs, also with photos.** 5 pass. 2 fail, only for the press fade: pressed 5/24, tap starts the zoom 0/18. (The bundle held the trace, that only writes to stderr.)
- New: testAViewThatIsLetGoWhileItFliesIsGone (the flying view is removed and nothing holds it any more; two steps later the Screen is really freed) passes, steps 5 to 24 equal.
- New: testAViewThatIsReplacedWhileItFliesShowsTheNewOne (another LoomView takes the place of the flying one, once at rest, once with a zoom of its own) passes, steps 5 to 28 equal.
- Read, a view that goes: SceneCarry holds the painters weak, `hand` and `paint` end the kept scene when one is gone, `finish` clears elements, closures and canvases at the next painted frame. The closures of `live` hold the painter unowned, but they are only called after the weak one was found.
- Read, windows: the kept scene is in `stage::Stage`, that `panes::Kept` swaps per window, and each window's screen has its own `ownCarry`. A second window that opens does not touch the first. A window that closes: `panes::closed` selects another one, then drops the state of the closed one with its kept scene. The callbacks ask `RenderWindows.current.screen`, for a window without a screen `pass` is false and the frame is painted. window.rs has a test with two windows (a_photo_that_one_window_awaits_is_painted_by_the_others_too), it passes. A window that closes during a flight has no test of its own.

## a. Compile check-wheel-5 62e6fad5: yes, no fix needed
- Host library (release, feature capture), all Swift sources and all tests of Devkit/desktop (`swift build --build-tests -Xswiftc -gnone`, debug): no error.
- `cargo test --lib --locked --features capture` in Devkit/gpui: 859 passed, 0 failed, 13 ignored. a_sound_is_decoded_once_and_broken_data_is_not_kept passes here.

## b. SceneCarryTests on check-wheel-5 62e6fad5, debug, each test in its own process, four side by side, once
**No picture differs, in every single step of every test.** 27 tests: 17 pass, 10 fail, all 10 only for too few moved steps (or the photo fault of the test, see c). Seed 1 after step 29, which differs on 3c5e2889, is equal here, so the fixes repair a real fault. Logs: logs/scenecarry-62e6fad5.

Cause of every failure, from a throwaway trace (scripts/trace.py, the last step count of each test):

| test | moved / wanted | cause |
|---|---|---|
| testAZoomInAViewLooksLikeAPaintedOne (3 to 5) | 10/13 | fault of the test: the photo of `play` is dead in tests with views (see c), tiles wait for it. With check-apps-2 it passes |
| testAZoomBesideOtherViewsLooksLikeAPaintedOne | 10/13, 0/13, 10/13 | the same, passes with check-apps-2 |
| testAViewThatComesOrGoesDuringAZoomIsShown | 7/10, 7/10 | the same, passes with check-apps-2 |
| testACaretInAViewBlinksBesideAZoomInAnotherView | 10/13 | the same, passes with check-apps-2 |
| testAZoomIsKeptAgainAfterATap | 5/24 | the press fade: a tapped tile fades back for 0.2 s after the finger is up (LoomPressFeedback.fadeDuration), `fades` is not empty, `isCalm` is false, so all these frames are painted in full |
| testAZoomThatStartsWithATapInAViewIsKept | 0/18 | the same. The zoom lasts 0.2 s, the fade too, so nothing is left to move |
| testAZoomBesideAViewThatCannotBeKeptIsPaintedUntilItCan (pressed) | 4/24, with check-apps-2 5/24 | the same, in the other view |
| testATapDuringAZoomIsShown | 2/4 twice | the same, a fade longer than the rest of the zoom |
| testAThemeOrASizeThatChangesDuringAZoomIsShown (size) | 3/4 | a new size ends all flights, 3 steps come before it. The wanted number is one too high |
| testTheClockMovesOnInACarriedFrame | 11/12 | three tiles that come into the window are refused when they are painted late (`Stage::settle`, carry.rs:669), these frames are full. In this test no photo is ever shown |

**What this means for an app: a zoom that starts with a tap is painted in full for the first 0.2 s, as long as the tile fades back. A zoom of 0.3 s then keeps about a third of its frames, one of 0.2 s none.** The wanted numbers of the tap tests can not be reached without moving a kept scene while something fades.

Second finding, corrected: in a view the window's screen starts to paint before the view knows of its animation (`awaitsChange` asks `nextUpdate`, that is only set in the layout of the view), so the first frame of a flight is not kept. I tried to keep it (ask the runtime for a waiting animation, 2 lines). All pictures stay equal and the number of moved steps stays the same in every failing test, because the second frame is painted in full in any case, also in a screen of its own (trace: "asked true" in the frame after the change). So the change gains nothing and is not pushed.

## c. SceneCarryTests on 3c5e2889 (the new tests, without the fixes), debug, each test in its own process, four side by side, once
Command: `scripts/carrytests.sh 3c5e2889 BUNDLE LIB SceneCarryTests 4`. The host library is that of c2f5b6a5, its Rust is the same. Logs: logs/scenecarry-3c5e2889. 27 tests: 16 pass, 11 fail.

**One picture differs: testAZoomInterruptedAtAnyMomentLooksLikeAPaintedOne, seed 1, after step 29.** The test stops at the first difference, so later seeds are not known.

**The three new tests pass without the fixes, so here they test nothing:**
- testAPictureThatWaitsOutsideTheWindowIsShownWhenItComesIn (all 7 contents pass; fix 6075cb7e)
- testATileThatLeavesAndIsInterruptedFliesFromItsPlace (all turns 6 to 16 with both wheels; fix 33dd5d58)
- testAWheelInTheMiddleOfAListShowsTheRowsItBuilds (all 4 cases; fix de1821fd)
No test of this class fails for bf840c88 or c7e27988 in a way that names them. 62e6fad5 has its own test in window.rs, not run on the old code here.

The other failures are too few moved steps, no picture differs: caret in another view 10/13, tap 2/4 twice, size 3/4, view comes 7/10, view goes 7/10, pressed beside a view 4/24, zoom in a view 3 to 5 10/13, beside other views 10/13, 0/13, 10/13, tap starts the zoom in a view 0/18, kept again after a tap 5/24, clock 11/12.

Cause of the failures of kind "photo" (`loom_image_show` is false, line 47): the test, not the product. `views(...)` calls prepareDesktopText, that is a capture, and the end of a capture empties the picture store (`media::reset`). `play` creates its photo before that. So the photo named "photo" was never shown in any test with a view, and every tile that has it waits for it during the whole flight.

## 2. SceneCarryTests on check-apps-1 1891e1c7 (= check-wheel-4 c2f5b6a5 + one line in the tests), debug, 14:00 UTC
Command: `scripts/carrytests.sh tree-test SceneCarryTests 3` (each of the 24 tests in its own process, three side by side, once so far).

**No picture differed in any test. 14 of 24 pass, 10 fail.** Two kinds of failure, both in the logs (logs/scenecarry-1):
- "too few": fewer moved steps than wanted.
- "photo": `XCTAssertTrue(loom_image_show(...))`, line 47, is false in tests with views. In these the photo named "photo" may never have been shown, so their equal pictures do not prove anything about photos yet.

Pass: testTheClockMovesOnInACarriedFrame, testATileWhoseCornersChangeWithoutPaintingThemIsCarried, testACarriedZoomLooksLikeAPaintedOne, testAWheelDuringAFlightBesideStandingRowsLooksLikeAPaintedOne, testAPhotoThatArrivesDuringAZoomIsShown, testAZoomInterruptedAtAnyMomentLooksLikeAPaintedOne, testAThemeOrASizeThatChangesDuringAZoomIsShown, testATapDuringAZoomIsShown, testAPointerThatHoversOverMovingTilesIsShown, testTilesThatLeaveAndComeBackDuringAZoomAreShown, testAVideoInATileKeepsPlayingDuringAZoom, testAFrameThatIsAskedForDuringAFlightDoesNotEndIt, testRowsAreReplayedBesideAFlight, testPhotosOfAViewThatArriveDuringAZoomAreShown.

| failing test | kind | moved / wanted |
|---|---|---|
| testAWheelDuringAZoomMovesTheKeptScene | too few, by 1 to 3 | 10/13, 17/18, 18/21, 26/29, 3/5, 9/10 |
| testABarThatFadesDuringAZoomLooksLikeAPaintedOne | too few | 1/107, 7/113, 11/117, 25/131, 34/141, 34/142 twice |
| testAZoomIsKeptAgainAfterATap | too few | 1/2, 1/8, 27/48, 41/60 |
| testACaretBlinksBesideAZoom | too few | 0/14, 18/46, 36/64, 56/84, 70/84, 70/108 twice |
| testAZoomThatStartsWithATapInAViewIsKept | too few | 0/4, 0/10, 0/20, 11/30 |
| testAZoomInAViewLooksLikeAPaintedOne | too few (3 to 5 only) and photo | 0/2, 2/7, 7/15, 16/24, 24/32, 25/33 |
| testACaretInAViewBlinksBesideAZoomInAnotherView | too few | 65/108 (124 steps, the zoom ends before) |
| testAZoomBesideOtherViewsLooksLikeAPaintedOne | too few and photo | second view alone: 0/4, 0/12, 0/29, 0/30; first: 3/4, 10/12, 27/29, 28/30; both: 3/4, 4/12, 20/29 |
| testAViewThatComesOrGoesDuringAZoomIsShown | too few and photo | hidden 0/1, 0/2, 4/6, 6/11, 6/12, 16/22, 24/30; removed 12/22, 12/30 |
| testAZoomBesideAViewThatCannotBeKeptIsPaintedUntilItCan | too few and photo | pressed 0/6, 0/16, 4/24 |

"moved" here is frames painted without the carry minus frames painted with it. Causes: being searched.

## 1. Compile: does check-wheel-4 compile? The sources yes, the tests no, one error at two places
- check-wheel-4 = c2f5b6a5 (contains check-wheel-3 = 3ebe28bb). The host library (`cargo rustc --release --locked --lib --crate-type cdylib --features capture`) and all Swift sources of Devkit/desktop compile, debug, without an error.
- The test target does not: SceneCarryTests.swift lines 245 and 262, `play(grid, ...)` gets a String where it now wants an Opening. Log: logs/compile-check-wheel-4.txt.
- Fix: check-apps-1, `play(alone(grid), ...)` at both places, no expectation changed. With it `swift build --build-tests -Xswiftc -gnone` is complete, no other error.
- 3ebe28bb alone was not built.
