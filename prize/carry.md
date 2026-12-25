# KEY carry: the zoom port, compile, test, compare, count. The pull request waits for this one.

Branch `check-carry-1` (on `carry-finished-scene`, on main 82acdb12). `carry-finished-scene` is the GPUI side: the stage keeps the finished scene with the places of its parts and moves it to a later time. `check-carry-1` adds the Swift side: SceneCarry.swift and its use in Painter, Animations, RenderWindow, RowReplay, Screen. It has never been compiled.

1. Compile, debug with tests and Release in parallel. What does not compile: smallest fix as a commit on `check-carry-2`, go on with that. List every fix with its reason.
2. SceneCarryTests, then the complete LoomDesktop suite, the root suite, `cargo test --lib --features capture` in Devkit/gpui. Known: `a_sound_is_decoded_once_and_broken_data_is_not_kept` fails on main too. Any other failure: alone twice, then on main.
3. `prepare.sh` for main 82acdb12 (NAME main) and for the branch (NAME carry). Pictures: `pair.sh SCENE - main main+ carry` for media-grid-zoom, media-grid-fling, search-typing, chat-fling-live, sticker-grid-fling. All 240 steps equal, or the step, the size of the difference and the cause. The letters in the output say what a step did: m moved, a full because asked, c full because the kept scene could not, f full, i idle. Equal pictures with no m prove nothing: report the number of m with every comparison.
4. Counts: the same five scenes, main against carry. media-grid-zoom first. Report mean of all 240, change frames (the 10 dearest of main), p99, max. No scene may get dearer beyond the scatter of main against main+.
5. For every step of media-grid-zoom with c or f instead of m: the reason, by reading or with a throwaway counter. The experiment this comes from moves 225 of 240 and has 13 full steps, but the port of step 1 does not yet move late photos and scrolling, so fewer are expected.
6. Try to break it: input during a flight, resize during a flight, theme change, a second flight that interrupts the first, a tile that leaves and comes back, a screen reader switched on, hover over a moving tile, a caret that blinks, a video tile. Write a test for each one that goes wrong, fix it in `check-carry-2` and following.

## Notes of the author of the port
- `check-carry-1` = 980e8b15 (step 1, flights) and 3d4908ee (step 2, photos that arrive during a flight). Compile and test 980e8b15 first, then 3d4908ee. If 3d4908ee does not build at once, take the pictures and counts on 980e8b15 and go on with the photos after that.
- Tests that matter most, in this order: testACarriedZoomLooksLikeAPaintedOne, testAZoomInterruptedAtAnyMomentLooksLikeAPaintedOne, testRowsAreReplayedBesideAFlight, testAThemeOrASizeThatChangesDuringAZoomIsShown, testAPhotoThatArrivesDuringAZoomIsShown; of main's own testRowsReplayWhileAnotherRowMoves and OneImplementationRatchetTests.
- The picture tool sleeps 0.3 s per step so that a photo arrives one step after it was asked for: no times and no counts with LOOM_SHOTS set.
- Expected full frames (letter a) in media-grid-zoom: the 10 changes of the column count, all 20 wheel steps (scrolling is step 3, not written) and each step in which the bench announces photos, because BenchPictures calls loom_host_redraw. So fewer moved steps than 225 are no failure.
- media-grid-fling, chat, stickers and search are expected to have 0 m and the cost of main.
