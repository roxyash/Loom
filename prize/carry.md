# KEY carry: the zoom port, compile, test, compare, count. The pull request waits for this one.

STATE 13:58 UTC, replaces the steps below. DON'T carry the corner radius: it is done, 2351d407, and so are the wheel, the fading scroll bar, rows that come in and photos that arrive. The candidate is `check-wheel-2` = e45ad74f, your fixes 53242832, f50a95b7, 778aa7e6, 7de3d2e9, 1208697f and 6b9228ef are in it. Commits after it (check-wheel-3 and following) are not compiled yet, leave them to their author.
Your new part, so that nobody does it twice (KEY whole does media-grid-zoom, its causes and the suites):
A. Packages of main bed25979 and e45ad74f. Pictures of all 240 steps and counts of the main thread, main twice, for media-grid-fling, chat-fling-live, sticker-grid-fling, search-typing and chat-stream-burst. No other picture, no scene dearer than the scatter of main. A scene that is dearer: which function, with callgrind.
B. Peak memory of media-grid-zoom and chat-fling-live, five runs of each side in turns: VmHWM and private memory at the end.
C. The screen reader: a flight with access::is_active() true must give painted frames and the right places in the tree. Write the test if it is possible without a desktop.
Push to verify-carry after every scene. There is no hurry any more (Loom #3576: speed work waits until the app runs on Linux and Windows), so be right instead of fast. Never open a pull request.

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
