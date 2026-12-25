# proof: results, newest first

Machine: Ubuntu 24.04 x86_64, 4 cores, 15 GB. Swift 6.2.3 from the Docker image swift:6.2.3-noble (/usr copied to /opt/swift, swift.org is blocked here), Rust 1.100.0.
Tested: check-base-4 7f906ed7 and check-base-5 b9c2e0cc (one number in a test differs), against main 5985f907.

## In short
- **check-base-4 and check-base-5 do not compile, one word in a test: take check-proof-2** (= check-base-5 and the fix) or check-proof-3 (and the new tests).
- With it no test fails: all SceneCarryTests with every step (50 on check-proof-3), 3866 other LoomDesktop tests, 4165 LoomTests, 936 Rust tests. No picture differs.
- Two pieces were not proven by their tests. `awaitsAnimation` works and has a test now (check-proof-3). `look.blur == 0` in contentEndsOutside changes no picture that could be found, and costs 2 moved steps.
- The step after a change is painted in full only in the test window, not in a real one.
- No fault found when a window closes or is hidden during a flight.

## 1. Compile
- **check-base-4 7f906ed7 does not compile, the tests of LoomDesktop: SceneCarryTests.swift:927, `missing argument for parameter #6 in call`** (and `cannot convert value of type '(Int, Stage) -> Void' to expected argument type 'String'`). testThePhotosOfAPressedTileThatArriveWhileItFadesAreShown of 7f906ed7 hands its film over as an argument, not as a closure behind the call, so the name of the case has to be there. Smallest fix, one word: branches **check-proof-1** (on check-base-4) and **check-proof-2** (the same commit on check-base-5 b9c2e0cc, which has the same error). Everything below runs with it. The sources of the library and of LoomDesktop compile without a fix.
- With it library and all tests compile, debug.
- **SceneCarryTests, every step, each in its own process, sources of 7f906ed7: 48 tests, no picture differs, 47 pass.** The one that fails is the known number: blur(40) moves 3 steps, 4 are wanted, check-base-5 wants 3. `scripts/proof-tests.sh plain plain0 proof 4 none all`, logs/scenecarry-base-4.txt. Moved steps of the facts are in section 2.
- check-proof-3 034f3730, the same way: 50 tests, **50 pass, no picture differs**, logs/scenecarry-proof-3.txt.
- `cargo test --lib --locked --features capture`: **936 passed, 0 failed, 18 ignored**.

## 2. Each fact, with the piece in and taken out
Switches: `scripts/proof-mut.py`, runs: `scripts/proof-facts.sh 4` (Swift, all steps, own processes) and `scripts/proof-rust.sh` (Rust, `desktop::`). Numbers in logs/facts.txt. With every piece in all of them pass and every picture is equal.

| fix | with it | taken out | noticed |
|---|---|---|---|
| 486396af / 3486d6c4, rows asked by their views | testRowsWithATransition...: 22 of 32 moved in both cases | the case without a transition differs after step 12, the case with opacity stays equal (22) | yes |
| the same | testRowsThatAWheelBuildsDuringAZoom...: 22, 22, 3 moved | all three cases differ, after step 12, 8 and 12 | yes |
| 7ffb3b47, the child 200 above its tile | 22 moved | differs after step 8, as calculated | yes |
| **7ffb3b47, the blurred tile** | 3 moved | **5 moved and every picture is equal** | **no, this case does not prove the fix** |
| 0cc3afc7, `gapphotos` | a_part_in_place_is_painted_between_the_shapes_that_fly passes | it fails, and only it (895 passed, 1 failed) | yes |
| 33504e56, only a painted frame says that a text zooms | testATextOfAnotherSize...: **36 of 48 moved** | 1 of 48. In Rust a_shape_in_place_that_cannot_be_moved_ends_the_kept_scene fails, and a_zooming_letter_in_a_picture_is_rastered_in_the_steps_of_the_window too | yes |
| a84a5cf6, `dropMotions` in `cull` | testAPartOfAPressedTile...: **28 of 42 moved** | differs after step **25**, not 24 | yes |
| **ec5dc487, `awaitsAnimation`** | 5 of 12 in all four cases | **5 of 12 in all four cases, "in a page" too** | **no, the test passes both ways** |
| 7f906ed7, a missing photo of a pressed tile | testThePhotosOfAPressedTile...: **22 of 36 moved** (22 calculated) | **14**, not 18, both with the Swift condition and with `loom_carry_await` taken out; pictures equal | yes, by the number |

### blur(40): which steps are painted (trace, logs/trace-none-rows.log.gz)
Step 2 (the change), 3 (`starts false, flies true`, nobody refused it), then 4, 5 and 6 are moved. In step 7 `newRowsStayOutside` refuses: the wheel built rows 55 to 59, each is a group with a zstack at y 528 that is outside itself, but its content is not, because `look.blur == 0` is false for the blurred child. So 3 is right for the rule as it stands and the author's reading is right. Step 3 is asked for by the host (`asked true`, no redraw waiting): the change of step 2 left a redraw that is settled only after the paint of step 2. That is the reading of the author, and it is so.
**In a real app window that step does not exist.** The program in an X window (Xvfb, `scripts/proof-app.sh`, a grid that zooms by a tap, five taps, logs/trace-app-window.log.gz): in each of the five zooms 2 painted frames, the change and the landing, and 12 moved ones, the first of them right behind the change (`asked false`). The grid has no photos, so this says nothing about the 53.7 M of the first zoom of KEY apps: there the photos arrive.
From step 8 on nothing is kept any more until the end (`starts false flies false`, the zoom is not taken up again after the refused frame although it flies until step 38), so the case has only these three steps.
With 7ffb3b47 taken out steps 7 and 8 are moved too, with the new rows left out, and step 9 is refused because the rows themselves are near the window. In step 8 the blurred tile is still so far below the window that nothing of its blur is seen. Then blurs of 40, 80, 120 and 200, in black and red, in the same test: 3 moved with the condition, 5 without, **every picture equal in all of them**. Cause, seen in painted runs only: a tile with blur(80) shows nothing in this capture window as soon as its own rectangle is outside, black and white give the same picture at 5, 25, 55 and 88 points below the window (at 20 points inside they differ). So no picture can prove `look.blur == 0`, and it costs 2 moved steps here. Not tried with a window that has glass effects. The condition could go, the author decides.

### Why the test of ec5dc487 does not notice `awaitsAnimation` (trace, logs/trace-*-click.log.gz)
**The line does what it says, only the test cannot see it.** With it the change frame is kept (`starts true, opened true`), without it it is not (`opened false`) and only the next one is. But the test window paints once more inside step 2, after the click. So the frame that the line wins is painted anyway and both ways move 5. The line should not go out because of this test. The test in branch **check-proof-3** (7d7b5c60) puts one more frame right behind the click: **6 of 12 moved in all four cases with the line; without it 5 in "in a page", "in a view" and "beside a view", 6 alone.** So the line is proven there.

## 3. A window that closes or is hidden during a flight (new tests, check-proof-3, 034f3730)
- Rust, `cargo test ... desktop::window`: 53 passed. New: a_window_that_closes_during_a_flight_is_not_asked_again_and_leaves_the_other_flight_alone (two flying windows, either closes in frame 1 to 7, with a photo that arrives after it or a wake that is still due: the other one shows the same places in every frame), the_last_window_can_close_in_every_frame_of_a_flight, a_window_that_is_hidden_during_a_flight_shows_the_right_place_when_it_is_back (hidden for 1 to 8 frames, also past the landing: nothing is painted or moved while hidden, every later frame is at the right place, no frame is asked for at the end).
- Swift: testAWindowThatClosesDuringAZoomLetsItsScreenGo (the screen is gone at once at 5 moments of the flight, the next frame is empty, also with a redraw or a photo after it), testAZoomGoesOnAfterFramesThatNobodySaw (a gap of 0.05 or 0.4 s in the zoom, every step equal, 16, 14, 5 and 4 of 26 moved). Both pass.
- A real X window: taken away and mapped again during a zoom, it comes back with a painted frame and goes on; closed during a zoom by WM_DELETE_WINDOW the program ends with 0.
- **Address sanitizer, the Rust side** (`scripts/proof-asan.sh`, the pinned 1.100.0 has the runtime; `desktop::window`, `desktop::stage::carry`, `desktop::panes`, `desktop::media`, with use after return, without the leak check): 209 passed, no report. The Swift side did not run under it.
- **What they do not prove:** `!window.is_visible()` in `carried_frame` taken out, the hidden test still passes. The canvas has a check of its own (`NEXT.take().filter(|n| window.is_visible()...)`), so the old picture stays anyway. The closing tests found no fault, and there is no piece to take out for them.

## 4. The complete LoomDesktop suite
**3866 tests without SceneCarryTests (those are in section 1), 3 skipped, 0 failed**, sources of 7f906ed7, debug, 3 processes, `scripts/proof-suite.sh`, logs/suite-base-4.txt. Nothing failed, so nothing had to be repeated on main. 
**Root target LoomTests: 4165 tests, 2 skipped, 0 failed** (sources of check-proof-2, debug, `scripts/proof-root.sh tree-proof`, logs/root-loomtests-base-5.txt).
**Main 5985f907 was not run, neither the desktop suite nor the root target:** with no failure on the branch there is none to look for on main.

## 5. The style of the diff against main 5985f907 (read, `scripts/proof-unused.py`, no change made)
- No comment is added anywhere, no `unsafe`, no long dash.
- No unused function: every name the diff adds to the sources has a user in the sources, except the three below.
- **Only there for a test:** `loom_host_send_frame` with `Step::Frame` and `is_drawn` in window.rs and its line in loom_host.h (behind `capture`, only SceneCarryTests calls it; `loom_host_send_mouse` and the others of main are of the same kind). `place_for_test` and `shown_places` in access.rs stand behind `#[cfg(test)]` among the sources, not in a tests module.
- Not private any more: `Screen.loadMore`, because `passes` asks it from SceneCarry.swift.
- 1836 lines of carry.rs, more than half of them its tests: a reader may ask for a file of their own.

