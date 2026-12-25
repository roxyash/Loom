# proof: results, newest first

Machine: Ubuntu 24.04 x86_64, 4 cores, 15 GB. Swift 6.2.3 from the Docker image swift:6.2.3-noble (/usr copied to /opt/swift, swift.org is blocked here), Rust 1.100.0.
Tested: check-base-4 7f906ed7 and check-base-5 b9c2e0cc (one number in a test differs), against main 5985f907.

## 1. Compile
- **check-base-4 7f906ed7 does not compile, the tests of LoomDesktop: SceneCarryTests.swift:927, `missing argument for parameter #6 in call`** (and `cannot convert value of type '(Int, Stage) -> Void' to expected argument type 'String'`). testThePhotosOfAPressedTileThatArriveWhileItFadesAreShown of 7f906ed7 hands its film over as an argument, not as a closure behind the call, so the name of the case has to be there. Smallest fix, one word: branches **check-proof-1** (on check-base-4) and **check-proof-2** (the same commit on check-base-5 b9c2e0cc, which has the same error). Everything below runs with it. The sources of the library and of LoomDesktop compile without a fix.
- With it library and all tests compile, debug.
- **SceneCarryTests, every step, each in its own process, sources of 7f906ed7: 48 tests, no picture differs, 47 pass.** The one that fails is the known number: blur(40) moves 3 steps, 4 are wanted, check-base-5 wants 3. `scripts/proof-tests.sh plain plain0 proof 4 none all`, logs/scenecarry-base-4.txt. Moved steps of each case follow from a second run.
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
Step 2 (the change), 3 (`starts false, flies true`, nobody refused it), then 4, 5 and 6 are moved. In step 7 `newRowsStayOutside` refuses: the wheel built rows 55 to 59, each is a group with a zstack at y 528 that is outside itself, but its content is not, because `look.blur == 0` is false for the blurred child. So 3 is right for the rule as it stands and the author's reading is right. Who asks for step 3 follows.
From step 8 on nothing is kept any more until the end (`starts false flies false`, the zoom is not taken up again after the refused frame although it flies until step 38), so the case has only these three steps.
With 7ffb3b47 taken out steps 7 and 8 are moved too, with the new rows left out, and step 9 is refused because the rows themselves are near the window. In step 8 the blurred tile is still so far below the window that nothing of its blur is seen. Stronger blurs are being tried.

### Why the test of ec5dc487 does not notice `awaitsAnimation` (trace, logs/trace-*-click.log.gz)
**The line does what it says, only the test cannot see it.** With it the change frame is kept (`starts true, opened true`), without it it is not (`opened false`) and only the next one is. But the test window paints once more inside step 2, after the click. So the frame that the line wins is painted anyway and both ways move 5. The line should not go out because of this test. A test that has a moved frame right behind the click is being built.

