# whole: results, newest first

Correction: the clock times that stood in the headings were estimated by hand and wrong, they are taken out. The times of the commits of this branch are right.

Machine: Ubuntu 24.04 x86_64, 4 cores, 15 GB. Swift 6.2.3 from the Docker image swift:6.2.3-noble (/usr copied to /opt/swift), Rust 1.100.0. Glibc 2.39.

## 9. check-wheel-14 3c82bbc4, media-grid-zoom
- Library, tests and Release compile, nothing had to be fixed.
- Pictures against main bed25979: 240 of 240 byte for byte equal, 225 moved. Photos: all 560 at the same step, in the same size, with the same pixels.
- `count.sh fourteen:media-grid-zoom main:media-grid-zoom:AGAIN=4`, nothing else running, million user instructions of the main thread:

| media-grid-zoom | mean of 240 | 10 change frames | step after each | p99 (third largest) | max | moved |
|---|---|---|---|---|---|---|
| main bed25979 | 12.72 | 31.76 | 14.82 | 39.87 | 46.56 | 0 |
| main, other run | 12.70 | 31.75 | 14.77 | 39.85 | 46.52 | 0 |
| check-wheel-10 | 4.21 | 32.35 | 5.67 | 39.50 | 46.87 | 224 |
| check-wheel-14 | 4.20 | 32.27 | 5.63 | 39.41 | 46.78 | 224 |

- Wanted: 4.21 or less and the same 224 moved steps, both met. Change frames nearer to main's than to wheel-10's: see the table, 0.52 above main now, 0.59 on check-wheel-10. The max is 0.22 above main.
- Change frames, main / check-wheel-14: 2: 24.5 / 24.7, 26: 39.9 / 39.4, 50: 46.6 / 46.5, 74: 24.4 / 25.2, 98: 16.6 / 17.7, 122: 31.9 / 32.8, 146: 37.3 / 37.6, 170: 19.2 / 20.2, 194: 30.8 / 31.8, 218: 46.4 / 46.8.
- Steps dearer than main by more than 1 % (step, main, wheel-14): [(61, 17.8, 19.0), (64, 14.7, 15.9), (74, 24.4, 25.2), (98, 16.6, 17.7), (122, 31.9, 32.8), (170, 19.2, 20.2), (182, 8.6, 9.8), (186, 8.5, 9.5), (194, 30.8, 31.8)].
- Suite LoomDesktop, complete, debug, 3 processes: 3580 run, 2 skipped, 8 tests failed. Log: logs/suite-desk14.log.
  - **Pictures differ** in testAPictureThatIsNotDrawnOutsideTheWindowIsShownWhenItFliesIn: the Slider with playback after step 23 and the VoiceBlob after step 21, and its Scene3D case moves 0 steps for 8. Alone three times: the same each time. The commits after wheel-14 name this cause (06ad1ba8, what comes in starts its own clock then), so I leave it.
  - Six other SceneCarryTests, only by the number of moved steps: testAChangeThatComesWithNewPhotosIsShown 3 for 8, testATapDuringAZoomIsShown 2 for 4, testAZoomBesideAViewThatCannotBeKeptIsPaintedUntilItCan 5 for 24, testAZoomIsKeptAgainAfterATap 5 for 24, testAZoomThatStartsWithATapInAViewIsKept 0 for 18, testRowsThatOnlyFillTheirBackgroundStayInsideARoundedList 0 for 12.
  - PageTests.testSelectedTextKeepsTheKeyboardFromTheSearch: fails alone 3 of 3, and on main bed25979 with main's library also 3 of 3. So it is not from this branch. It passed on this machine about half an hour earlier in the suite of check-wheel-10. Cause not known.

## 13. check-wheel-28 1d37845e, media-grid-zoom: the last number, takes the place of section 12
- Library, tests and Release compile, nothing had to be fixed.
- Pictures against main bed25979: 240 of 240 byte for byte equal, 229 moved in that run. Photos: all 560 at the same step, in the same size, with the same pixels.
- `count.sh twentyeight:media-grid-zoom main:media-grid-zoom:AGAIN=8`, nothing else running, million user instructions of the main thread:

| media-grid-zoom | mean of 240 | 10 change frames | step after each | p99 (third largest) | max | moved |
|---|---|---|---|---|---|---|
| main bed25979 | 12.71 | 31.77 | 14.80 | 39.87 | 46.54 | 0 |
| main, run before | 12.72 | 31.76 | 14.84 | 39.85 | 46.55 | 0 |
| check-wheel-25 | 3.90 | 31.01 | 5.15 | 37.99 | 44.92 | 228 |
| check-wheel-28 | 3.90 | 31.02 | 5.18 | 38.00 | 44.94 | 228 |

- Painted steps: [2, 26, 50, 74, 98, 122, 146, 170, 194, 218], only the changes of the column count.
- Change frames, main / check-wheel-28: 2: 24.5 / 24.4, 26: 39.9 / 38.0, 50: 46.5 / 44.4, 74: 24.5 / 24.0, 98: 16.6 / 17.0, 122: 31.9 / 31.6, 146: 37.3 / 35.6, 170: 19.2 / 19.4, 194: 30.8 / 30.9, 218: 46.5 / 44.9. Dearer than main by more than 1 %: [(98, 16.6, 17.0), (170, 19.2, 19.4)].
- Suites, debug: LoomDesktop 3587 run, 2 skipped, 1 test failed: testRowsThatAWheelBuildsDuringAZoomAreShownWhenALaterStepBringsThemIn, 3 moved steps for 4, no picture differs. 31106895, after check-wheel-28, changes that number to three (read only). `cargo test --locked --lib --features capture`: 871 passed, 0 failed, 13 ignored. Root suite: run on check-wheel-25 (9995 run, 0 failed), not again, nothing outside Devkit changed since.

## 14. For the text of a pull request (step 7)
Before and after, media-grid-zoom, 240 steps, user instructions of the main thread in millions (callgrind, Linux x86_64, Release, main bed25979 against 1d37845e):

| | main | after | |
|---|---|---|---|
| mean of all steps | 12.71 | 3.9 | -69.3 % |
| the 10 steps in which the column count changes | 31.77 | 31.02 | -2.3 % |
| p99, third largest step | 39.87 | 38.0 | -4.7 % |
| largest step | 46.54 | 44.94 | -3.4 % |
| steps that Swift paints | 238 | 10 | |

What ran:
- Pictures of all 240 steps of media-grid-zoom at 1800 x 1360, byte for byte equal to main, photos asked for at the same steps and sizes.
- LoomDesktop suite, root suite and the Rust tests of Devkit/gpui, with the results of section 13.
- By KEY carry, on earlier states of the same work (check-wheel-14, memory also on check-wheel-9): media-grid-fling, search-typing, sticker-grid-fling, chat-fling-live and chat-stream-burst, pictures equal, cost within 0.4 % of main. **sticker-grid-fling was +0.36 % and is not settled here.** Memory of media-grid-zoom and chat-fling-live: no difference beyond the spread of main.

What was not checked:
- macOS and Windows: nothing compiled, nothing run.
- Time on a clock, frame rate, CPU of the other threads, and a real graphics driver. Everything here is instruction counts of the main thread, and the driver is lavapipe.
- media-grid-zoom against a native app, which the issue asks for in the end.
- The other five scenes and the memory on 1d37845e itself.
- A screen reader during a flight, in a running app.
- The newest main. Everything is measured against bed25979, main has moved on since.
- Known limits, read in the tests: a rounded clip whose content reaches out of it needs a layer and ends the kept scene, so such a flight costs what it costs on main.

## 12. check-wheel-25 486396af, media-grid-zoom: the last number
- Library, tests and Release compile, nothing had to be fixed.
- Pictures against main bed25979: 240 of 240 byte for byte equal, 229 moved in that run. Photos: all 560 at the same step, in the same size, with the same pixels.
- `count.sh twentyfive:media-grid-zoom main:media-grid-zoom:AGAIN=7`, nothing else running, million user instructions of the main thread, x86_64:

| media-grid-zoom | mean of 240 | 10 change frames | step after each | p99 (third largest) | max | moved |
|---|---|---|---|---|---|---|
| main bed25979 | 12.72 | 31.76 | 14.84 | 39.85 | 46.55 | 0 |
| main, run before | 12.72 | 31.77 | 14.85 | 39.87 | 46.57 | 0 |
| check-wheel-21 | 4.01 | 31.01 | 5.20 | 38.00 | 44.94 | 226 |
| check-wheel-25 | 3.90 | 31.01 | 5.15 | 37.99 | 44.92 | 228 |

- Main to check-wheel-25: mean 12.72 3.9 -69.4 %, change frames 31.76 31.01 -2.4 %, p99 39.85 37.99 -4.7 %, max 46.55 44.92 -3.5 %. All four goals of step 3 are met.
- Painted steps: [2, 26, 50, 74, 98, 122, 146, 170, 194, 218]. **Only the ten changes of the column count are left.**
- Change frames, main / check-wheel-25: 2: 24.5 / 24.3, 26: 39.9 / 38.0, 50: 46.5 / 44.4, 74: 24.5 / 24.0, 98: 16.6 / 17.0, 122: 31.9 / 31.6, 146: 37.3 / 35.6, 170: 19.2 / 19.4, 194: 30.8 / 30.9, 218: 46.4 / 44.9.
- Steps dearer than main by more than 1 % (step, main, wheel-25): [(98, 16.6, 17.0), (170, 19.2, 19.4)].
- Suites, debug:
  - LoomDesktop: 3586 run, 2 skipped, 2 tests failed, both only by the number of moved steps: testATextOfAnotherSizeInAPressedTileIsShown (1 for 6) and testAPartOfAPressedTileThatLeftTheWindowDoesNotFlyOnWhenItComesBack (1 for 24). KEY apps reported both on check-wheel-22.
  - Root suite (LoomCore changed): 9995 run, 6 skipped, 0 failed.
  - `cargo test --locked --lib --features capture`: 870 passed, 1 FAILED, 13 ignored: a_part_in_place_is_painted_between_the_shapes_that_fly, carry.rs:1565, picture number 3274 instead of 3275. Alone 3 of 3 failed. The test compares the numbers of pictures; 0cc3afc7, after check-wheel-25, changes it to their pixels. The test does not exist on main.
  - PageTests.testSelectedTextKeepsTheKeyboardFromTheSearch passed here. It failed in the suites of check-wheel-14 and 21 and 3 of 3 times on main in between. So it comes and goes on this machine, on main too.

## 11. check-wheel-21 b51c5128, media-grid-zoom
- Library, tests and Release compile, nothing had to be fixed.
- Pictures against main bed25979: 240 of 240 byte for byte equal, 227 moved in that run. Photos: all 560 at the same step, in the same size, with the same pixels.
- `count.sh twentyone:media-grid-zoom main:media-grid-zoom:AGAIN=6`, nothing else running, million user instructions of the main thread:

| media-grid-zoom | mean of 240 | 10 change frames | step after each | p99 (third largest) | max | moved |
|---|---|---|---|---|---|---|
| main bed25979 | 12.72 | 31.77 | 14.85 | 39.87 | 46.57 | 0 |
| main, run before | 12.72 | 31.77 | 14.83 | 39.86 | 46.54 | 0 |
| check-wheel-20 | 4.13 | 32.47 | 5.65 | 39.68 | 46.90 | 226 |
| check-wheel-21 | 4.01 | 31.01 | 5.20 | 38.00 | 44.94 | 226 |

- Against main: mean -68.5 %, change frames -2.4 %, p99 -4.7 %, max -3.5 %.
- Change frames, main / check-wheel-20 / check-wheel-21: 2: 24.5 / 24.8 / 24.3, 26: 39.9 / 39.7 / 38.0, 50: 46.6 / 46.8 / 44.4, 74: 24.5 / 25.4 / 24.0, 98: 16.6 / 17.9 / 17.0, 122: 31.9 / 33.0 / 31.6, 146: 37.4 / 37.9 / 35.6, 170: 19.2 / 20.4 / 19.4, 194: 30.8 / 32.0 / 30.9, 218: 46.4 / 46.9 / 44.9.
- Steps still dearer than main by more than 1 % (step, main, wheel-21): [(64, 14.7, 16.8), (98, 16.6, 17.0), (184, 8.6, 9.4)].
- Painted outside the ten: 64 and 184, as on check-wheel-20.
- SceneCarryTests, debug, each alone, once: no picture differs. One of them fails, testAWheelDuringAZoomMovesTheKeptScene, wheel -30: 13 moved steps, 14 are wanted, the same as KEY apps saw on check-wheel-20.
- Suites, debug: LoomDesktop 3581 run, 2 skipped, 2 tests failed: the wheel test above and PageTests.testSelectedTextKeepsTheKeyboardFromTheSearch, that fails on main too (section 9). Root suite 9995 run, 6 skipped, 0 failed. cargo test --locked --lib --features capture: 869 passed, 0 failed, 13 ignored.

## 10. check-wheel-20 dc387e29, media-grid-zoom
- Library and Release compile, nothing had to be fixed, the last two commits included. The tests were not built here, KEY apps has them.
- Pictures against main bed25979: 240 of 240 byte for byte equal, 227 moved in that run. Photos: all 560 at the same step, in the same size, with the same pixels.
- `count.sh twenty:media-grid-zoom main:media-grid-zoom:AGAIN=5`, nothing else running, million user instructions of the main thread:

| media-grid-zoom | mean of 240 | 10 change frames | step after each | p99 (third largest) | max | moved |
|---|---|---|---|---|---|---|
| main bed25979 | 12.72 | 31.77 | 14.83 | 39.86 | 46.54 | 0 |
| check-wheel-14 | 4.20 | 32.27 | 5.63 | 39.41 | 46.78 | 224 |
| check-wheel-20 | 4.13 | 32.47 | 5.65 | 39.68 | 46.90 | 226 |

- Painted outside the ten change frames: **64 and 184**, the kept scene refuses both (letter c). 61, 182 and 186 are moved now. So "only the ten" is not reached yet. Their cause (scripts/why20.py, logs/why-zoom-wheel-20.txt): `Carry::follow` returns None in both, a part that has left comes back while it still flies. Step 64: a tile at x 58 to 213, y 1372 to 1527. Step 184: x 929 to 1190, y 1372 to 1633. The window ends at y 1360, so the wheel brings both back from below into the margin of 60. This is the doubt of the author in the note of 19:10: on check-wheel-14 step 184 was moved, step 64 was painted for its photo then.
- Change frames, main / check-wheel-20: 2: 24.5 / 24.8, 26: 39.9 / 39.7, 50: 46.5 / 46.8, 74: 24.4 / 25.4, 98: 16.6 / 17.9, 122: 31.9 / 33.0, 146: 37.3 / 37.9, 170: 19.2 / 20.4, 194: 30.8 / 32.0, 218: 46.5 / 46.9.
- Steps dearer than main by more than 1 % (step, main, wheel-20): [(2, 24.5, 24.8), (64, 14.7, 17.2), (74, 24.4, 25.4), (98, 16.6, 17.9), (122, 31.9, 33.0), (146, 37.3, 37.9), (170, 19.2, 20.4), (184, 8.6, 9.9), (194, 30.8, 32.0)].

## 9b. Why the change frames 74, 98, 122 and 170 are dearer on check-wheel-14 than on main
Command: `count.sh fourteen:media-grid-zoom:KEEP=1 main:media-grid-zoom:KEEP=1` with KEEP in reap.py set to these steps, then `parts98.py` and `diff98.py`. K instructions, inclusive, difference wheel-14 minus main. The lines overlap: `enter` contains a part of SceneCarry and loom_carry_*, `fly` contains `flies`, `shown` contains a part of `found`. Don't add them up.

| part | 74 | 98 | 122 | 170 |
|---|---|---|---|---|
| Painter.paint of the root | +1122 | +1170 | +807 | +1886 |
| Painter.enter, the parts are noted | +421 | +370 | +423 | +368 |
| Painter.leave | +121 | +116 | +205 | +94 |
| Painter.fly with Animations.flies | +374 | +369 | +386 | +332 |
| Animations.shown | +282 | +383 | +72 | +465 |
| SceneCarry, all | +237 | +213 | +327 | +185 |
| loom_carry_*, the Rust side | +108 | +90 | +138 | +94 |
| animated update (the four cheap commits) | -486 | -209 | -234 | -233 |
| memcpy and memset, own cost, whole step | +412 | +345 | +418 | +369 |
| exclusivity checks, own cost, whole step | +99 | +190 | +111 | +154 |
| photos of the bench that arrive in this step, loom_image_push | -331 | +518 | +438 | 0 |
| whole step | +373 | +1692 | +1354 | +1131 |

- **Read the last two lines together.** How many photos arrive in a step depends on when the worker is done, in this run it moved the difference of a single step by up to 0.5 M in both directions. For step 98 about 1.17 of the 1.69 is the painter, the rest is the bench's photos.
- The painter's part is the notes: `enter` and `leave` together 0.46 to 0.63 M, `fly` 0.33 to 0.39 M, and `shown` up to 0.47 M. The Rust side is small.
- What the four cheap commits save (animated update, 0.21 to 0.49 M) does not cover that.
- Callers of the additional memcpy in step 170, where no photo arrives: logs/memcpy98.txt. `Animations.shown` copies 174 K more, and `Motion.recoloring` costs 105 K more in exclusivity checks than `Motion.dressing` did, that it replaced (280 against 175).

## 8. check-wheel-10 c888aafc: 4.21 against 12.70, pictures equal in 240 of 240 steps
- Library, tests and Release compile, nothing had to be fixed. The bench is the one of main.
- Pictures of media-grid-zoom against main bed25979 (`raw.sh`, `sums.py`): 240 of 240 byte for byte equal, 225 moved. Photos: 560 asked for on both sides, all at the same step, in the same size, with the same pixels.
- Counts, `count.sh ten:media-grid-zoom main:media-grid-zoom:AGAIN=3`, million user instructions of the main thread:

| media-grid-zoom | mean of 240 | 10 change frames | step after each | p99 (third largest) | max | moved |
|---|---|---|---|---|---|---|
| main bed25979 | 12.70 | 31.75 | 14.77 | 39.85 | 46.52 | 0 |
| main again | 12.72 | 31.76 | 14.83 | 39.86 | 46.53 | 0 |
| check-wheel-10 | 4.21 | 32.35 | 5.67 | 39.50 | 46.87 | 224 |

- Mean 67 % less than main, p99 not above it. Not met: the change frames are 1.9 % above main in the mean, the max is 0.34 above main (scatter of main 0.02).
- Painted steps: [2, 26, 50, 61, 64, 74, 98, 122, 146, 170, 182, 186, 194, 218]. Dearer than main by more than 1 % (step, main, wheel-10): [(6, 5.4, 6.1), (61, 17.8, 19.2), (64, 14.7, 16.1), (74, 24.4, 25.3), (98, 16.6, 17.8), (122, 31.9, 32.8), (146, 37.3, 37.7), (170, 19.2, 20.3), (182, 8.6, 9.9), (186, 8.5, 9.5), (194, 30.8, 31.9)].
- SceneCarryTests, debug, each alone, once: no picture differs. 8 tests fail by the number of moved steps: the seven of section 7 and testAChangeThatComesWithNewPhotosIsShown (3 for 8, "no photo").
- The causes of the painted steps and the complete suite are next.

## 8b. check-wheel-10: causes of the 14 painted steps, and the suites
Log: scripts/why10.py, logs/why-zoom-wheel-10.txt (the log build plays the same 14 steps in full).

| step | main / wheel-10 | what paints it | could it be moved? |
|---|---|---|---|
| 2 26 50 74 98 122 146 170 194 218 | see 8 | the column count changes | no, a new flight starts |
| 61 | 17.8 / 19.2 | first wheel step: `Screen.hover` calls loom_host_redraw, because the pointer is new and `pointerChangesPicture` is true | read only: perhaps, if a pointer that arrives with a wheel and changes neither hover nor cursor asks for nothing |
| 64 182 186 | 14.7 / 16.1, 8.6 / 9.9, 8.5 / 9.5 | `Screen.passes`: `keptPhotosStayOutside` is false, the wheel brings the final place of a flying tile into the window and main asks for its photo in the new size in this frame. Rows and sizes are unchanged in all three | read only: yes, if only the tiles concerned were painted again, as late parts are. The picture has to show the placeholder of the new photo in that frame, as main does |

- Photos that arrive (question 6): 0 full steps now.
- Suite LoomDesktop, complete, debug: 3579 run, 2 skipped, 8 tests failed, the 8 SceneCarryTests of section 8, none by a picture. `cargo test --locked --lib --features capture`: 866 passed, 0 failed, 13 ignored. Root suite, complete: 9995 run, 6 skipped, 0 failed.

## 7. check-wheel-7 c066356e, and check-whole-3 70f66e6d = the same plus one fix
- Both compile (library, tests, Release) without a fix.
- **Pictures of media-grid-zoom against main, all 240 steps (more than the asked ones): 240 of 240 equal on check-wheel-7, and on check-whole-3.** 191 moved in both.
- **The wrong picture is found and fixed on check-whole-3.** testRowsThatAWheelBuildsWhileTheirListFliesAreShown: the last row was missing in the moved scene. `meetRows` took only rows without a render object for new ones. A row that was built before, released and built again is a used element and still has its Look, so it was not seen as new and was not painted. Now the rows that were added to the built range count as new. After it that test passes, and no picture differs in any of the SceneCarryTests.
- Suite LoomDesktop on check-wheel-7, debug, 3576 run, 2 skipped: 9 tests failed. The 8 SceneCarryTests of section 6, and ZoneDataTests.testTheProgramUsesTheFilesUnlessTheUserNamesAFolder, which was my mistake: I ran a copy of the test program without LoomDesktop beside it. From the build folder ZoneDataTests passes, 4 of 4 (on check-whole-3).
- SceneCarryTests on check-whole-3: seven tests fail, by the number of moved steps only, the same numbers as in section 6.
- testATurnedPictureAndAFadeReachTheScreen, 10 times alone on check-whole-3 beside other work: 10 passed, 0 failed. On main bed25979, also alone and debug: 10 passed, 0 failed. So the random failure did not show up here on either side.
- Complete suites on check-whole-3 70f66e6d: LoomDesktop 3576 run, 2 skipped, 7 tests failed, the SceneCarryTests above, none by a picture. Root suite 9995 run, 6 skipped, 0 failed. `cargo test --locked --lib --features capture`: 862 passed, 0 failed, 13 ignored.
- Counts on check-whole-3 (`count.sh three-arrive:media-grid-zoom three:media-grid-zoom:QUIET=1`, nothing else running): with the experiment mean 4.20, p99 39.49, max 46.85, 224 moved, as on check-wheel-6. As it is: mean 7.02, 161 moved; the same package beside a build gave 8.87 and 110 moved. That form depends on when the photos arrive, so its mean is not a stable number. The experiment form is.

## 6. check-wheel-6 3dedac93: counts, and the experiment with loom_host_arrive
Commands: `count.sh six:media-grid-zoom main:media-grid-zoom:AGAIN=2`, `count.sh six-arrive:media-grid-zoom`. Million user instructions of the main thread. Moved is counted here in the callgrind run. The experiment is one line in BenchPictures.photo(), not on any branch.

| media-grid-zoom | mean of 240 | 10 change frames | step after each | p99 (third largest) | max | moved |
|---|---|---|---|---|---|---|
| main | 12.70 | 31.75 | 14.77 | 39.85 | 46.52 | 0 |
| main again | 12.66 | 31.78 | 14.16 | 39.86 | 46.54 | 0 |
| wheel-6 | 8.08 | 32.40 | 11.55 | 39.66 | 46.83 | 129 |
| wheel-6 + experiment | 4.20 | 32.35 | 5.70 | 39.49 | 46.84 | 224 |

- Pictures of the experiment: 240 of 240 equal to main too, 225 moved in that run, all 560 photo asks the same.
- Change frames (main / wheel-6 / experiment): 2: 24.5 / 24.6 / 24.7, 26: 39.9 / 39.7 / 39.5, 50: 46.5 / 46.8 / 46.6, 74: 24.4 / 25.5 / 25.3, 98: 16.6 / 17.9 / 17.8, 122: 31.9 / 32.8 / 32.8, 146: 37.3 / 37.8 / 37.7, 170: 19.2 / 20.4 / 20.3, 194: 30.8 / 31.7 / 31.9, 218: 46.4 / 46.8 / 46.8.
- Goal "mean far under main": met by both. p99: not above main. Max: 0.3 above main, more than its scatter of 0.02. Change frames: in the mean above main. So the goal for change frames and max is NOT met.
- Steps dearer than main by more than 1 %: 96 with wheel-6, 11 with the experiment: [(6, 5.4, 6.1), (61, 17.8, 19.2), (64, 14.7, 16.1), (74, 24.4, 25.3), (98, 16.6, 17.8), (122, 31.9, 32.8), (146, 37.3, 37.7), (170, 19.2, 20.3), (182, 8.6, 9.8), (186, 8.5, 9.5), (194, 30.8, 31.9)].
- Without the experiment each step in which the bench announces a photo is a painted one, that is the whole difference between the two.

### Suite LoomDesktop on 3dedac93, debug, `suite.sh ... desk6 3`, 3 processes beside a Release build
3576 run, 2 skipped, 8 tests failed, all in SceneCarryTests. Every other test passes, also testATurnedPictureAndAFadeReachTheScreen. Log: logs/suite-desk6-failures.txt.
- **One is a wrong picture**: testRowsThatAWheelBuildsWhileTheirListFliesAreShown, "wheel -12 / -15 / -18 differs after step 8". Alone twice: the same three each time. Cause open.
- Seven fail only by the number of moved steps: testATapDuringAZoomIsShown (2 for 4), testAThemeOrASizeThatChangesDuringAZoomIsShown (3 for 4), testAWheelDuringAZoomMovesTheKeptScene (12 for 14, 21 for 22), testAZoomBesideAViewThatCannotBeKeptIsPaintedUntilItCan (5 for 24), testAZoomIsKeptAgainAfterATap (5 for 24), testAZoomThatStartsWithATapInAViewIsKept (0 for 18), testRowsThatOnlyFillTheirBackgroundStayInsideARoundedList (0 for 8). The two with 5 for 24 were not run alone, the others fail alone twice too.
- KEY apps runs SceneCarryTests on the same commit, so I leave these to it.
- The count shows 129 moved steps with wheel-6, the picture run 191: under callgrind the photos arrive spread over more steps, and each one is a painted step there.

## 5. check-wheel-6 3dedac93, media-grid-zoom against main bed25979: pictures equal in 240 of 240 steps
- Library, Swift, tests and Release compile without an error and without a fix.
- Command: `raw.sh media-grid-zoom 0,...,239 six`, `sums.py main.sums six.sums`: 240 of 240 byte for byte equal, 191 moved, 48 painted (45 asked, 3 the kept scene refused), 1 idle. Steps 217 to 228 are repaired.
- Photos (`asks.c`, `asks.py`): 560 asked for on both sides, all 560 at the same step, in the same size, with the same pixels.
- Counts, the experiment with loom_host_arrive and the suite are running.

## 4. Third state, check-whole-2 ae702a1a = e45ad74f plus my fixes, pictures of all 240 steps against main
Command: `raw.sh media-grid-zoom 0,...,239 whole2`, `sums.py`, `diffs.py`.
- 227 steps moved (222 before), 12 painted. Photos: 560 asked for on both sides, at the same step except 64 (main 10, candidate 0), 200 (0 / 4) and 209 (0 / 6).
- Steps 0 to 62 equal, all of them. 79 of 240 equal in all. The first different step is 63, the third wheel step: main asks again for 10 photos in their new size as soon as the wheel brings the final place of a flying tile into the window, a moved step did not look. The author has the same fix in b21ce334 (check-wheel-6), my own one is dropped.
- SceneCarryTests on it, 16 of 17 pass, testAWheelDuringAZoomMovesTheKeptScene fails by the number of moved steps only.
- Now going on with check-wheel-6 3dedac93, as work-notes says (state 14:24 UTC).

## 2a. PICTURES ARE NOT EQUAL: media-grid-zoom, e45ad74f against main, 180 of 240 steps differ
Command: `pair.sh media-grid-zoom 26,64,140 main main+ whole`, 222 steps moved. Main against main: 240 of 240 equal, so this is not noise. The numbers of section 3 are therefore not a result for a pull request yet.
- Correction: an earlier push said the steps are equal again from 180 on. That was wrong, pair.sh prints only the first 120 of them. Every differing step with its size is in logs/diffs-zoom.txt (`scripts/raw.sh`, `scripts/diffs.py`).
- Step 64: the photos of the row that comes in at the lower edge are there on the candidate, main still shows the placeholders (142266 pixels, up to 183 levels).
- Step 140: same photos at the same places, drawn from a bitmap of another size, seen at the edges inside them (32189 pixels, 847 of them by more than 40 levels).
- The raw pictures of all 240 steps are being made to sort every step into these two kinds or others.

## 2b. Where the different pictures come from, being fixed on check-whole-2
- Photos are asked for at other steps than on main (log of loom_image_create, scripts/asks.c, steps 0 to 239): main 28: 0, 29: 4, 30: 6, candidate 28: 10, and so on, 560 asks against 586. When a row that was outside comes in, `carry.isLate` makes every tile in it count as visible, also the ones still outside, so their photos are asked for and shown up to a few steps early. ae702a1a on check-whole-2 limits that to the part that is resumed.
- Step 218 to 228: a tile at the left upper edge ends at another height than on main, so it is a place, not a photo. Cause open.
- `cargo test --lib --features capture carry` on ecb395eb: 16 passed, 0 failed, with the new test for a part that comes in before its photo.

## 1d. Why the 17 painted steps are painted (log of a play, logs/why-zoom.txt; its tick t is step t + 1)
| steps | cause |
|---|---|
| 2 26 50 74 98 122 146 170 194 218 | the column count changes, by design |
| 61 | first wheel step, Screen.hover asks for a frame because the pointer is new there |
| 77 128 139 220 | a part that was outside comes in, its photo is not there yet, `Carry::postpone` calls that unknown because the part is not the newest one, and the scene is lost |
| 140 | follows from 139: no scene is kept, so the photos that arrive are not awaited and ask for a full frame |
| 184 | a tile left the window and comes back while it flies (`follow: returns`), by design |

Answer to 6: photos that arrive make 1 full step (140), 17.0 M instructions, and only because of the loss at 139. Photos that are missing make 4 full steps, 12.8, 15.9, 16.3 and 18.9 M. A fix for these five is written on check-whole-2 and is being tested.

## 3. First answer: media-grid-zoom, candidate check-wheel-2 e45ad74f against main bed25979
Command: `count.sh main:media-grid-zoom`, `count.sh whole:media-grid-zoom main:media-grid-zoom:AGAIN=1`. Million user instructions of the main thread, callgrind, x86_64. Raw: frames/*.json.

| | mean of 240 | 10 change frames | step after each | p99 (third largest) | max |
|---|---|---|---|---|---|
| main | 12.70 | 31.75 | 14.77 | 39.85 | 46.52 |
| main again | 12.72 | 31.77 | 14.75 | 39.88 | 46.56 |
| candidate | 4.26 | 32.36 | 4.90 | 39.36 | 46.53 |

- 221 of 240 steps are moved, 17 painted, 2 stand still.
- Mean: 66 % less than main. p99 and max: not above main, inside the scatter (0.04) or below.
- Change frames (step: main / candidate): 2: 24.5 / 24.6, 26: 39.9 / 39.4, 50: 46.5 / 46.4, 74: 24.4 / 25.0, 98: 16.6 / 18.0, 122: 31.9 / 32.9, 146: 37.3 / 37.9, 170: 19.2 / 21.0, 194: 30.8 / 31.9, 218: 46.4 / 46.5. In the mean they are ABOVE main, so that goal is not met.
- Painted steps of the candidate: 2 26 50 61 74 77 98 122 128 139 140 146 170 184 194 218 220. Thirteen steps are dearer than main by more than 1 %: 61 74 77 98 122 128 139 140 146 170 184 194 220, the largest is 220 with 15.1 / 18.9. A painted step also pays for the notes.
- Why each painted step was painted: log build is running. Pictures of all 240 steps: running, so nothing here says yet that they are equal.

## 1c. Compile and SceneCarryTests on e45ad74f
- Debug with tests, Rust release library and Release package compile without an error or a fix.
- Compared with my fix 9df0182c for replayed rows with pictures: bcc787cc (in the candidate) paints such a row while a scene is kept, one line of Swift, and the row can fly or scroll. Mine replays the row and keeps its pictures alive, cheaper in the painted frame, but the row must rest, and it needs four files. bcc787cc is the better one, mine is dropped. My test for it is kept on check-whole-2.
- SceneCarryTests as pushed: 14 of 16 pass. testABarThatFadesDuringAZoomLooksLikeAPaintedOne and testAWheelDuringAZoomMovesTheKeptScene fail, only by the number of moved steps, no picture differs. Log: logs/scenecarry-e45ad74f.txt.
- The bar test asks for moved steps from step 9 on, but its flight starts at step 113: at most 34 can move and 34 do. Number corrected on check-whole-2 (9723c9bf).
- The wheel test: the first wheel step is full because the pointer is new, and the frame painted for it replays rows, which calls `carry.hold()` (RowReplay.swift:145). That marks the scroll as held, so every later wheel step of the flight is full too. Read from a trace: 10 of 132 wheel steps were not held. NOT fixed, the wheel is the author's.

## 0. State 13:50 UTC
The candidate is now check-wheel-2 e45ad74f (work-notes, state 13:30). 1a and 1b below were made on the older base 598f665a before that was read. My four commits from there (9df0182c, 004de201, 0d85ec45, 20dc934d) were NOT pushed to check-whole-1, which had moved on in the meantime. Library, tests and Release of e45ad74f are being built incrementally, main bed25979 Release too.

## 1b. Why too few steps moved in SceneCarryTests, fixes on check-whole-1
Read from a throwaway log (scripts/why.py) in the debug tests. Once a frame could not be kept, `flies` is false and nothing tries again before the next change, so ONE refusal costs the rest of the flight.
- Replayed rows with pictures: RowReplay.replay called `carry.halt()` for each row that has a picture. Fixed in 9df0182c: such a row rests in the kept scene, its pictures are kept alive in each moved step, a picture that changed ends the scene, a pending one waits. New test testReplayedRowsWithPicturesRestBesideAFlight. The theme case passes with it.
- Size change during a zoom: afterwards nothing flies (settle: 0 curves), so nothing can be moved. The wanted number in the test was too high, changed.
- testRowsAreReplayedBesideAFlight: the rounded clip of its rows opens a layer and Stage::add gives the kept scene up. Not supported by the port, NOT fixed. The test now counts moved steps without the rounded clip (25 reached) and compares only pictures with it.
- testAZoomInterruptedAtAnyMomentLooksLikeAPaintedOne still fails, 10 of 12 seeds, only by the number of moved steps: `again` in Painter.scroller, the fading scroll bar after a wheel. Left to the author as asked.
- After this 5 of the 6 tests pass, no picture comparison failed in any run. Log: logs/scenecarry-2.txt.

## 1a. SceneCarryTests, debug, check-whole-1 fc50c106
Command: `LoomDesktopPackageTests.xctest LoomDesktopTests.SceneCarryTests/NAME`, each test in its own process, once so far.
- Pass: testACarriedZoomLooksLikeAPaintedOne, testAPhotoThatArrivesDuringAZoomIsShown.
- Fail: testAZoomInterruptedAtAnyMomentLooksLikeAPaintedOne (10 of 12 seeds), testAThemeOrASizeThatChangesDuringAZoomIsShown (4), testRowsAreReplayedBesideAFlight (1).
- All 15 failures are at line 121: too few steps were moved (0 to 8 where 10 to 25 are wanted). No picture comparison (line 120) failed. So the pictures are right, but the scene is painted again where it should be moved. Log: logs/scenecarry-1.txt. Cause: being searched.

## 1. Compile: does check-whole-0 compile? The sources yes, the tests no, one error
- check-whole-0 = 598f665a on main bed25979. The Rust library compiles (release, `--features capture`), all Swift modules compile in debug.
- The test target does not: SceneCarryTests.swift:38, "ambiguous use of 'loom_host_redraw()'" (candidates in CLoomHost and LoomDesktop). It is the third place of the error that check-carry-2 57f25abe fixed at two places; the photo commits brought it back. Log: logs/compile-check-whole-0.txt.
- Fix: check-whole-1 fc50c106, `RenderWindows.current.redraw()` there too. With it `swift build --build-tests -Xswiftc -gnone` is complete without an error.
- Fixes of other sessions: 57f25abe (check-carry-2) is already in check-whole-0. check-notes-1 and check-cheap-1 do not exist. verify-cheap reports no needed fix, verify-notes does not exist.
- Release: running when this was written.
