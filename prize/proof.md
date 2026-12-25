# KEY proof: the tests of the zoom on the new main, before anything is sent

STATE 23:35 UTC: take **`check-base-5` = b9c2e0cc** in place of check-base-4: the same with one line in a test. The author found the cause of the case with blur(40): the 4 was wrong, not the branch. In the test window the step after every change is painted in full too (the redraw of the change is still pending after the paint, so the window asks for one more frame: trace of check-wheel-20, zoom in step 2, step 3 `asked true`), then 4, 5 and 6 are moved, step 7 builds the blurred row and is refused by design. That is read, not run: check it in one run (which steps are painted, who asks for them). If step 3 is painted for another reason, say so. Two more numbers by the same count: 7f906ed7 has 22 moved with and 18 without (not 23 and 19), the wanted 21 stays. 7ffb3b47 taken out: the child 200 above its tile should differ after step 8, the blurred tile after step 9, only by about 1 % of the colour at the edge. If that case stays equal, say so, then the test gets a stronger one.
One question for the run: is the step after a change painted in full in a real app window too? KEY apps has it at 53.7 M after the first zoom and at 4.3 to 5.7 M after the later ones, the bench moves it always.

KEY apps has ended with check-wheel-25 on the old main bed25979. Everything after it (check-wheel-26 to 30) was only read, on the old main nobody has run a test of it. The request will stand on the new main, so the proof is made there, once.

Branch: **`check-base-4` = 7f906ed7**: main 5985f907, check-wheel-27 (as check-base-3 = a45148bb of KEY base), and two commits picked on top without a conflict: 33379d6b (= check-wheel-28, stickers) and 7f906ed7 (= check-wheel-29, the photo of a pressed tile that arrives while it fades). check-wheel-30 (the stage lookup) is not in it, KEY tap decides about it, and it conflicts in DesktopStage.swift.
Rules: README.md of this folder. Read results.md of verify-apps (top block) and of verify-base (section 5) first, take their scripts.

KEY base runs the complete suite of check-base-3 and counts. Don't repeat that: yours is check-base-4 and the proofs.

1. Compile, library and all tests, debug. `cargo test --lib --locked --features capture`. All SceneCarryTests, every step, each in its own process: pictures, moved steps. Push that.
2. Each fact once with the piece in and once with it taken out (a test that passes both ways proves nothing, say so):
   - 486396af / 3486d6c4: testRowsWithATransitionThatAWheelBuildsDuringAZoomEnterInTheSameStep must fail without it.
   - 7ffb3b47: testRowsThatAWheelBuildsDuringAZoomAreShownWhenALaterStepBringsThemIn, the child 200 above its tile and the blurred tile. KEY base sees the case with blur(40) move 3 steps where 4 are wanted: why? The author is reading for the cause too; take what you see in the run (which step is painted and which condition asks for it) and write it down, don't change the number.
   - 0cc3afc7: a_part_in_place_is_painted_between_the_shapes_that_fly must pass, and fail with the switch `gapphotos` of KEY apps.
   - 33504e56: testATextOfAnotherSizeInAPressedTileIsShown, at least 30 moved, about 36 expected (1 before it).
   - a84a5cf6: testAPartOfAPressedTileThatLeftTheWindowDoesNotFlyOnWhenItComesBack, 28 calculated, 20 wanted. Without the line with `dropMotions` in `cull` step 24 must differ.
   - ec5dc487: the case "in a page" of testAZoomThatAClickStartsBetweenTwoFramesMovesFromItsSecondFrameOn: 5 with `awaitsAnimation`, 4 without.
   - 7f906ed7: Rust a_photo_that_is_missing_in_a_part_in_place_is_awaited and Swift testThePhotosOfAPressedTileThatArriveWhileItFadesAreShown (23 moved with, 19 without, at least 21 wanted). KEY tap has the same two on the old main: if it has pushed them already, only say whether yours agree.
3. A test for what KEY apps only read: a window that closes during a flight, and a window that is hidden and shown again during one. Nothing may hang, nothing may be read after it is freed (a run with the address sanitizer for the Rust side if the toolchain has it).
4. The complete LoomDesktop suite and the root target LoomTests, against main 5985f907: no new failure. Name every failure that main has too.
5. The style: no line in the diff against main that is only there for a test, no comment that explains what the code says, no unused function left over from the many versions. A list, no change.

Results: verify-proof. Code only if a test is new or a fault is fixed: check-proof-N, one commit each. Never open a pull request, never write in an issue.
