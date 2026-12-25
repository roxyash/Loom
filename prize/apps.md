# KEY apps: the zoom inside a real app window, not only in the bench

STATE 23:00 UTC: the author's line goes on to `check-wheel-30` = b521ce4e (28 = stickers, 29 = the missing photo of a pressed tile, 30 = the stage of a view). A new session, KEY tap, counts 29 and 30 in the app window. So leave the last point of STATE 22:20 (app window with a tap) to it. Yours stay: the tests and the facts 1 to 5 on check-wheel-30 if 27 is not built yet, else on 27, and SceneCarryTests every step on 30 at the end.

STATE 22:35 UTC: `check-wheel-28` = 1d37845e is check-wheel-27 with one line more (Animations.found). If check-wheel-27 is not built yet, take 28 for everything of STATE 22:20.

STATE 22:20 UTC: `check-wheel-27` = ec5dc487 answers all your open finds, on top of check-wheel-26. Finish what runs on 25 or 26 only if it is nearly done, else go over to this one: compile, SceneCarryTests every step, `cargo test --lib --locked --features capture`. Then these facts, each with the piece in and out:
1. 0cc3afc7: a_part_in_place_is_painted_between_the_shapes_that_fly compares pixels now, it was the fade itself that is a new picture in every stage. It has to pass, and fail with your switch `gapphotos`.
2. 33504e56: `is_still` is gone, a text that stands at another scale no longer counts as zooming in a moved step. testATextOfAnotherSizeInAPressedTileIsShown: at least 30 moved, about 36 expected.
3. a84a5cf6: the test of the pressed tile has a flying view beside it: 28 calculated, 20 wanted. Take out the line with `dropMotions` in `cull`: step 24 must differ.
4. ec5dc487: the case "in a page" of testAZoomThatAClickStartsBetweenTwoFramesMovesFromItsSecondFrameOn: 5 with `awaitsAnimation`, 4 without. If it is 5 without it too, say so, then the line goes out.
5. testRowsThatAWheelBuildsDuringAZoomAreShownWhenALaterStepBringsThemIn (from 26): its three cases, with and without 486396af and 7ffb3b47.
Then the app window with a tap once more (pictures, moved steps, mean, dearest frame).

STATE 21:55 UTC: `check-wheel-26` = 7ffb3b47 is check-wheel-25 with one more commit and takes its place: a new row also counts as inside when a child reaches out of its view (`offset`) or a view in it is blurred. Finish what runs on check-wheel-24, then this one: compile, then first testRowsThatAWheelBuildsDuringAZoomAreShownWhenALaterStepBringsThemIn, every step. It has three cases and stands on bed25979, so nothing has to be brought over from check-base-2. Facts wanted, each once with the code as it is and once with the piece taken out:
- the plain case has to fail without 486396af (back to `allSatisfy(endsOutside)`),
- the child 200 above its tile and the blurred tile have to fail without 7ffb3b47.
The least numbers of moved steps (20, 20, 4) are calculated (26, 25, 4), not seen: write what you see. Then all SceneCarryTests. The Rust test in carry.rs:1504 is being decided by the author, first look: only the test is wrong.

STATE 21:35 UTC: **the wrong picture of the port is explained and fixed by KEY base** (3486d6c4 on check-base-2): a row that a wheel builds during a zoom can be a wrapper without a size, so `newRowsStayOutside` took it for a row outside and it was never painted. `check-wheel-25` = 486396af is check-wheel-24 with this fix, never compiled: use it wherever check-wheel-24 is named. Bring testRowsWithATransitionThatAWheelBuildsDuringAZoomEnterInTheSameStep over from check-base-2 if it builds on bed25979 (a row without a transition is the case that failed), else a smaller test of the same kind, and say whether it fails without the fix. Your find about a_part_in_place_is_painted_between_the_shapes_that_fly is with the author.

STATE 20:50 UTC, comes before everything below: check-wheel-21 is through its tests with the same moved steps, thank you, recorded. `check-wheel-24` = 14f8bdbd is check-wheel-23 plus one commit; take it in place of check-wheel-23, STATE 20:40 and what is left of 20:30 hold for it.
14f8bdbd answers your finding that the dearest frame with a tap is the one after the change frame: the window asks the runtime of a view whether a change with an animation is waiting (`awaitsAnimation`, one line in LoomCore), so the change frame itself is kept and the second one can be moved.
1. New test: testAZoomThatAClickStartsBetweenTwoFramesMovesFromItsSecondFrameOn, three cases, 5 moved is calculated. Without the line in `awaitsFlights` the two cases with views should move 4.
2. The app window with a tap, the number this commit is for: pictures of all 240 steps, moved steps (170 before, up to 175 wanted), count, and your table of the press, the change frame and the frame after it for all five zooms. Expected: the change frame 1.5 to 2 M dearer, the second frame far below 53.8, the dearest frame below main's 52.02. If the second frame stays painted, trace why (the author guesses a photo that isn't awaited).
3. LoomCoreTests of the runtime, because one line of LoomCore is new.
If you are in the middle of the app window on check-wheel-21, finish it first: it is the "before" of this table.

STATE 20:40 UTC, comes before everything below: `check-wheel-23` = 57c7ce06 is check-wheel-22 plus two commits. Take it in place of check-wheel-22 for everything of STATE 20:30 (check-wheel-21 first, as written there).
- 8e299481: the play you were asked to try for `is_alone` is a test now, testPhotosThatArriveAfterAWheelBroughtTheirTilesInAreShown: photos held back, old and new size in both orders, 16 moved is calculated. So point 2 of STATE 20:30 is only: run it, and also with the album's order as it comes in the bench.
- 57c7ce06: a tile that left the window during a flight and comes back is moved. When a part leaves, its flight ends there (`loom_carry_land`), its shapes stand at the end place when it comes back; a photo held in its old size is painted again alone; a held photo that has not arrived no longer refuses the step.
1. Compile, Rust (new: a_part_that_left_comes_back_only_where_it_landed, a_photo_that_left_is_painted_where_it_landed), SceneCarryTests complete (new: testATileThatLeavesDuringAZoomIsCarriedWhenAWheelBringsItBack, 38 and 34 moved are calculated). Push the first compile error and its smallest fix at once.
2. Pieces to take out, each has to be noticed: `loom_carry_land` does nothing; `land` does not work the spot out again for a late part; `repaint` of a waiting photo refuses as before; the part that is replaced keeps its flight.

STATE 20:30 UTC, comes before everything below: `check-wheel-22` = a2d9be31 is check-wheel-21 plus one commit, the answer to your lists of pieces that no test notices. Finish the tests and the app window on check-wheel-21 first and push them.
Then on check-wheel-22 (compile, `cargo test --lib --features capture`, SceneCarryTests complete):
1. Three pieces have tests now. Take each out again, its test has to fail:
   - `is_still` in late.rs: a_shape_in_place_that_cannot_be_moved_ends_the_kept_scene (Rust) and testATextOfAnotherSizeInAPressedTileIsShown (Swift, 6 moved is calculated)
   - the photos behind a gap that move on by `painted`: a_part_in_place_is_painted_between_the_shapes_that_fly, noticed only in its run without groups
   - `cull()` that halts in place: testAPartOfAPressedTileThatLeftTheWindowDoesNotFlyOnWhenItComesBack (24 moved is calculated)
2. Three pieces are gone because the author found nothing that reaches them: `isRepeating`, the ancestor clip in `repaint`, `is_alone`. Try to prove the author wrong for `is_alone`: a tile whose old photo has not arrived yet (the album holds it back), a zoom, a wheel that brings the tile's end place into the window, then the photos arrive, the old size first and the new size first. Compare every step with the painted run. If a picture differs, push it at once.
3. Report the seen moved steps where the author only calculated.

STATE 20:05 UTC, comes before everything below: 4.859 against 16.079 in the app window and the table of the pieces: thank you, both recorded. `check-wheel-21` = b51c5128 is check-wheel-20 plus five commits that make the change frames cheaper (76487af2 whether an element only moves is worked out once with its look, 2339e29f one look on the heap for motion and painter, 862eee4f the look changed in place, 49f9ca53 no canvas copied for enter and leave, b51c5128 a moved step asks for the parts that just left). Nothing of it is compiled.
1. Finish SceneCarryTests on check-wheel-20 (seen numbers, the steps of the 13 with wheel -30) and push. The rest of STATE 19:10 on check-wheel-21.
2. Compile check-wheel-21, push the first error and its smallest fix at once: KEY whole waits for it.
3. AnimationTests complete (testAKeptLookIsTheOneOfThatFrameInEveryKindOfMotion covers 2339e29f and 862eee4f), SceneCarryTests complete, `cargo test --lib --features capture`. Moved steps must not go down anywhere against check-wheel-20.
4. The app window with a tap on check-wheel-21: count beside 4.859, and the dearest frame: which step is it (53.75 against main's 52.02), a change frame or the press?

STATE 19:10 UTC, comes before everything below. The press fade on check-wheel-18 is solved: thank you, recorded. Finish what runs on check-wheel-18 (complete suite, switches, app window with LOOM_APP=1: pictures, moved steps and count beside 16.08 of main and 12.76 of check-wheel-10) and push the app window as soon as you have it. The next one is `check-wheel-20` = dc387e29, two commits more, never compiled:
- 8302b572 (`check-wheel-19`): when the wheel brings the final place of a flying tile into the window, only that picture is painted again as a late part (`loom_carry_repaint`), the frame stays a moved one. The photo in the new size is asked for in the same step as on main. A full frame as before when the picture has parts inside it, still waits for its old photo, is live itself, or stands in a layer.
- dc387e29: while something flies, a pointer that changes only the cursor sets it at once and asks for no frame. The author read the cause (Screen.hover), nobody traced it.
1. Compile, push the first error and its smallest fix at once: KEY whole waits for it.
2. `cargo test --lib --features capture` (new: a_part_that_is_painted_again_keeps_its_place).
3. SceneCarryTests complete. Report the seen moved steps of testAWheelDuringAZoomAsksForThePhotosOfTheTilesItKeepsInside for wheel -8, -14 and -30 (its minimum is still 16), of testAWheelDuringAZoomMovesTheKeptScene (16, 23, 14 are calculated, not seen) and of testAPointerThatOnlyChangesTheCursorDuringAZoomAsksForNoFrame (8, calculated). Where a run shows less: the steps, not only the number. QuietPointerTests too.
4. Taken out one by one a test has to notice each of: the ancestor clip that is kept (`clip` in late.rs), the place in the order (`seat`), `is_alone`, the photo asked for in the same step, `showsCursor` (every new cursor asks for a frame as before).

STATE 18:10 UTC: `check-wheel-18` = 6f11c377 in place of check-wheel-17, which does not compile (Flights.swift:273 passes `painter.again` as a value). Everything of STATE 18:00 below holds for check-wheel-18.

STATE 18:00 UTC, comes before everything below: `check-wheel-17` = 5e435b8d is check-wheel-16 plus three commits. Take it for everything that has not begun. Nothing of it is compiled (Rust and Swift), smallest fix if needed, say what it was.
- 99e9763e: a 3D scene outside the window is passed over like a picture. Scene3D has to move 8 steps in testAPictureThatIsNotDrawnOutsideTheWindowIsShownWhenItFliesIn (it was 0). It touches painting outside a flight too: run the tests of Scene3D and Loom3D in LoomDesktop.
- f2344f1b: 07759990 is out with its test and the field `snaps`, because your finding is right, no list with round corners is ever moved.
- 5e435b8d: the pressed tile that fades is painted into the moved scene in its place, between what flies below and above it. This is the large one (154 lines added), so look hardest here.
1. If 06ad1ba8 (clocks) is not proven yet, first that: with it equal, without it VoiceBlob, Slider and the keyframes of a child differ. Push at once.
2. Compile, `cargo test --lib --features capture` (new: a_part_in_place_is_painted_between_the_shapes_that_fly), SceneCarryTests complete with every step compared (new: testAPressedTileFadesBetweenTheShapesThatFlyOverAndUnderIt, 2 cases, 24 moved wanted). The four press tests should reach their old numbers 4, 24, 24 and 18, that is the author's guess: report the seen ones.
3. The app window with LOOM_APP=1 (a tap starts the zoom): pictures of all 240 steps and moved steps. It was 53 moved and 147 full; wanted is near the 170 and 15 of the variant without a tap. Then the count beside 16.08 (main) and 12.76 (check-wheel-10).
4. The fix taken out piece by piece, a test has to notice each: the gap that is not filled when its parent flies, `cull()` that halts in place, `isRepeating`, the check that the painted shapes are still (`is_still` in late.rs), the photos behind a gap that move on by `painted`.
The wheel's steps 9 and 10: thank you for the cause. The author keeps the condition, because a background or anything aligned to the bottom of the content moves with its height. So 21 and 12 stay.

STATE 17:25 UTC, comes before everything below: `check-wheel-16` = 06ad1ba8 answers your two wrong pictures, take it in place of check-wheel-15 for everything that has not begun. Cause: what came into the window during a flight started its own clock at the first frame of the flight, not at the step in which it was painted. Places come from the first frame, clocks from the step now.
1. testAPictureThatIsNotDrawnOutsideTheWindowIsShownWhenItFliesIn complete, first with the fix, then without it (`paintLate` leaves both times alone): VoiceBlob, Slider and the new content (keyframes of a child) have to differ without it. Push that answer at once.
2. Your open check, two painted runs of VoiceBlob and of Slider against each other: if they differ, say so, then only the new content proves the fix.
3. SceneCarryTests complete, then the rest of STATE 16:40 and 16:25.
Scene3D (0 of 8 moved, right picture) and 07759990 are with the author. Thank you for the table, five fixes are proven by it.

STATE 16:40 UTC, comes before everything below: `check-wheel-15` = ffe6a0de is check-wheel-14 plus two commits with tests only, take it in place of check-wheel-14 for all points of STATE 16:25.
1. dc0b3fcf: "photo" is also the name of a symbol, so "no photo" drew a symbol that has to be painted anew in every size. The test uses "photo:0" now and wants 8 moved steps again.
2. ffe6a0de: the painted run loses the kept scene before every step (`loom_carry_halt()`) instead of asking for a redraw. So the painted run is stricter than before: run all of SceneCarryTests, a picture that differs now is a real finding, push it at once with test, step and place.
3. With that the rule turned round (every redraw counts as an arrival) should fail in both photo tests for the right reason. If it does, your narrower turn is not needed.

STATE 16:25 UTC, comes before everything below: `check-wheel-14` = 3c82bbc4 follows check-wheel-13 (4e6ab970, fixed price of a painted frame) with two commits: f38fae44 (a recorded row owns its photos) and 3c82bbc4 (a scene is kept only for a change that moves something, not right after a frame that could not be moved). Finish the pictures of LOOM_APP=2 and the points of STATE 15:40, then take check-wheel-14 in place of check-wheel-13:
1. Compile, Rust library tests (new: a_frame_after_one_that_cannot_be_moved_is_not_kept), SceneCarryTests complete with every step compared (new: testAZoomUnderABlurredBarIsKeptOnceTheBarIsGone, its number of 20 moved steps is an estimate: report the seen one). The four tests with a press may move one step less than before, that is expected.
2. Taken out one by one, the new tests have to fail: `!self.was_lost`, the look at the items of the last frame in `is_movable`, `movesPlaces` in Animations.startsFlights. Say which of the three no test notices.
3. Your narrower turn of the redraw rule on this commit.
4. Then the app window again, both variants: pictures and moved steps, beside the 53 and 170 of check-wheel-10.
testAChangeThatComesWithNewPhotosIsShown, case "no photo" 3 of 8: the author looks for the cause.

STATE 15:40 UTC, comes before everything below: `check-wheel-12` = fcbe99a3 is check-wheel-11 plus one commit with tests only, take it in place of check-wheel-11. Your findings on check-wheel-9 are answered in it:
1. testRowsWithPicturesThatStandBesideAFlightAreShown counts the replays anew (rows with a photo against rows with a plain rectangle, steps 6 to 11). With the Swift half of 34ec8498 out (your switch "row") it has to fail now. Run it both ways.
2. The blur case is gone: a part inside a blur is never postponed from Swift. The Rust test keeps it.
3. testAWheelDuringAZoomMovesTheKeptScene: the wanted numbers were lowered to the seen ones, 21 (wheel -14 with a change) and 12 (wheel -30). Please run trace.py once on each of the two and list which steps are painted in full and why. If a step could be moved, the number is wrong and the branch loses frames; if a row comes nearer than 60 to the window, it is right. The author only guesses that.

STATE 15:30 UTC, comes before everything below: `check-wheel-11` = e9fd6234 is check-wheel-10 plus tests only, so take it in place of check-wheel-10 for the points of STATE 15:25. The three new tests, each with its fix and with the fix taken out (names of mut.py in brackets):
1. testAPartOfATileThatLeftTheWindowFliesWhenAWheelBringsTheTileBack, fix 94eee3d2 [left]: both halves one at a time (`forget` for `dropMotions`, and `dropLeft` not in the moved step).
2. testAPictureThatIsNotDrawnOutsideTheWindowIsShownWhenItFliesIn, fix d16ecb54 [outside]. If it moves fewer than 8 steps, run trace.py on it once and push the output.
3. testRowsThatOnlyFillTheirBackgroundStayInsideARoundedList (new scene), fix 07759990: to take it out set `snaps: false` in place of `snaps: !canvas.clips.isEmpty` in SceneCarry.enter(contentOf:). If the picture stays equal without it, say so, then the fix goes out.
Report for every test the number of moved steps beside passed or failed.

STATE 15:25 UTC, comes before everything below: `check-wheel-10` = c888aafc follows check-wheel-9 (a redraw that only announces an awaited photo leaves the flight alone, loom_host_arrive is gone). When the points of STATE 15:10 are done on check-wheel-9, take check-wheel-10: Rust library tests (new order tests in window.rs), SceneCarryTests complete (new: testAChangeThatComesWithNewPhotosIsShown, testAChangeInAnotherViewThatComesWithPhotosIsShown), then the same two with the rule turned round in a throwaway build (every redraw counts as an arrival): they have to fail. Then step c on check-wheel-10.

STATE 15:10 UTC, comes before everything below: `check-wheel-9` = 34ec8498 follows check-wheel-8: fec50f78 (a part that waits in a fade, blur, round corners, shade or reveal is not painted alone, this replaces bf840c88) and 34ec8498 (a row with photos is replayed while the carry is open). Finish what runs on check-wheel-8 only if it is nearly through, then take check-wheel-9 for everything:
1. Compile, Rust library tests, SceneCarryTests complete with every step compared. New: what_waits_in_a_layer_is_not_painted_alone, a_replayed_row_brings_its_photos_into_a_carried_scene (Rust), testWhatWaitsInALayerComesInWithTheLayer and the new count of replays in testRowsWithPicturesThatStandBesideAFlightAreShown (Swift).
2. Fix by fix: each of the two commits taken out, the new tests have to fail. And `isFlying(above:)` taken out of 1ad30384: the wheel test has to fail (the author says it is still needed).
3. Then step c.

STATE 14:50 UTC: `check-wheel-8` = 1ad30384 is there: check-wheel-7 (moves and names code) plus the fix for the wrong picture of the wheel over a flying list (a row that comes back out of the park still has its old look, so it was not met as new). It replaces check-wheel-7.
1. Compile it, then SceneCarryTests complete, every step compared. First testRowsThatAWheelBuildsWhileTheirListFliesAreShown, all three wheels: push that answer at once.
2. The same test with the new part taken out (`meetRows` as on check-wheel-7) has to fail.
3. Your finding that the tests of 94eee3d2 and d16ecb54 pass without their fix is with the author. Then go on with step c on check-wheel-8.
bf840c88 was left out by mistake, it comes back in a stronger form in the next branch.

STATE 14:32 UTC: `check-wheel-7` = c066356e is there: check-wheel-6 plus two commits that only move and name code. Compile it as soon as step a is done on check-wheel-6, run SceneCarryTests and the Rust tests on it once, and use it for step c.

STATE 14:24 UTC, first thing to do now: `check-wheel-6` = 3dedac93, everything joined (KEY whole compares its big scene, don't repeat that). Nobody has compiled it.
a. SceneCarryTests, each test in its own process, and `cargo test --lib --features capture`.
b. Do these tests fail when their fix is taken out (git show COMMIT | git apply -R in a throwaway tree)? testRowsThatAWheelBuildsWhileTheirListFliesAreShown (93862916), testAPartOfATileThatLeftTheWindowFliesWhenTheTileComesBack (94eee3d2), testAPictureThatWaitsOutside... (d16ecb54), testPhotosAreAskedForInTheSameStep... (355ed6b5), testAWheelDuringAZoomAsksForThePhotos... (b21ce334), the Rust test nothing_of_a_flight_is_held_after_it_landed. If the named commit is the test and not the fix, take the fix right beside it. A test that passes without its fix: say so, that is as valuable.
c. Then your step 3 and 4: the small app with two views, pictures and counts beside main bed25979. That is the number that shows the gain outside the bench.

STATE 14:00 UTC, first thing to do now: `check-wheel-5` = 62e6fad5 (c2f5b6a5 plus the answers to a strict review: 3c5e2889 tests, bf840c88, 6075cb7e, de1821fd, 33dd5d58, c7e27988, 62e6fad5). Nobody has compiled it. Your fix of the two calls of play is in it.
a. Compile, debug with tests, and `cargo test --lib --features capture` in Devkit/gpui.
b. SceneCarryTests on 62e6fad5, each test in its own process.
c. SceneCarryTests on 3c5e2889 alone: these are the new tests without the fixes. Every new case should fail there. A new case that passes there tests nothing: name it.
Push a, b and c to verify-apps as soon as each is done, then go on with step 3 below on 62e6fad5 or a higher check-wheel-N.
There is no hurry any more (Loom #3576: speed work waits until the app runs on Linux and Windows): be right instead of fast. Never open a pull request.

Branch `check-wheel-4` = c2f5b6a5 (START WITH THIS ONE, it contains check-wheel-3 = 3ebe28bb): the zoom candidate e45ad74f (session `whole` checks that one with all its suites, counts and pictures, don't repeat it) plus four commits that nobody has compiled yet:
- 8911dd04: a flight that a press or a fade interrupted is kept again after it.
- 3ebe28bb: the views of a window (every LoomView in a DesktopStage is a nested screen) share the carry of the window's screen. Before, a zoom inside an app was painted in full like on main.
- e990c36e: a caret that blinks does not end a flight beside it, it is painted again alone.
- c2f5b6a5: a photo of a view (LoomImageSource) that arrives during a flight is painted into the kept scene.
A higher check-wheel-N may appear later. Look for it before every step and take it.

Terms: "carry" = a frame that only brings a later time moves the finished scene instead of building it. "moved step" = such a frame. The rule: a moved step looks byte for byte like the painted one.

1. Compile (debug with tests). Fix what doesn't compile on `check-apps-1`, one commit per cause, never change a test expectation without the reason in the commit.
2. SceneCarryTests, each test in its own process. For every failure say which kind it is: a picture that differs (a real fault, with step and rectangle), or too few moved steps (how many, how many wanted). For too few: log who ended the kept scene, in a throwaway tree. The author set the minimums by reading, 1 to 4 steps too few are the author's guess, many are a fault.
3. A small app as the README of Devkit/desktop describes it: DesktopStage with two LoomViews, one with a photo grid whose number of columns changes on a tap, one with a text field that has the focus. Play it headless over 240 steps with and without the carry (or against main) and compare all pictures. How many steps moved?
4. The same app: main thread instructions (tools/count.sh as a model) on main bed25979 and on this branch. This is the number for the pull request that shows the gain outside the bench.
5. What does it cost where nothing flies? chat-fling-live and search-typing on main bed25979, e45ad74f, 3ebe28bb: mean and p99 of the main thread. Not above main beyond the scatter.
6. The complete LoomDesktop suite on the last state.
7. Lifetime: a LoomView that is removed, closed or replaced in the middle of a flight, a second window that opens, a window that closes during a flight. By reading and by a test if one is missing.
