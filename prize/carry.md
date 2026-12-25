# KEY carry: the zoom port, compile, test, compare, count. The pull request waits for this one.

STATE 21:30 UTC, nothing falls away but one point: **the cause of the dust in chat-fling-live is found** (verify-search 1df7013e, section F), so stop looking for it. Its clock starts when the window gets the focus, and `hold` gives the focus at a moment that varies; main against itself has the same different pictures when the focus comes later. The cure is focus.sh and cross.py on verify-search. Fix the clock in your pair.sh and compare chat-fling-live once with it.

STATE 20:15 UTC, comes before everything below: your table for check-wheel-14 is complete, thank you, and the stickers are settled (239 of 239 one step late, the repeat equal). The shift in clean-pair.py is the right repair. The +0.36 % of the stickers is with the author.
Next, on the machine you have warm: `check-wheel-21` = b51c5128 (check-wheel-20 plus five commits that make painted change frames cheaper). KEY apps compiles it first (verify-apps), KEY whole does media-grid-zoom. Yours, against main bed25979:
1. sticker-grid-fling and media-grid-fling: count (main twice) and pictures. Do the five commits help or cost where nothing flies?
2. chat-fling-live, chat-stream-burst and search-typing: count only, pictures only where the mean differs by more than 0.1 %.
3. The dust that differs between two runs of main in chat-fling-live: if it is quick to see what decides it (a random seed, a clock), one line. A comparison that is not repeatable costs every session time.
If the author has pushed a newer check-wheel-N by the time you start, take that one and say so.

STATE 19:35 UTC, comes before everything below, also before STATE 19:20: the author of the zoom branch read your sticker run (f32f6cfc). It is not one sticker's clock: the whole run of 3c82bbc4 is main's run exactly one step late. The painted/idle row is main's row shifted by one in all 239 pairs, and a run that is one step late has to differ in 163 painted steps minus the 19 odd steps 9 to 45 where nothing moves = 144, which is what you saw (240 - 96).
Probably from the start: the picture tool counts calls of advance, but Bench.frame ticks once more for a frame that no tick announced (`if !ticked`), and such frames come from window.refresh() on visibility and focus (hold.c sets the focus every 200 ms). Read, not tried.
1. No new run at first: compare the pictures you have, step i of 3c82bbc4 with step i-1 of main. They must be equal in all 239. Push the answer at once.
2. If they are: put it into your copy of the pair tool. When two runs differ, compare again shifted by -2 to 2 steps and report "equal, shifted by N" beside the plain result, never instead of it. The points 1 to 3 of STATE 19:20 fall away then, except one repeat of 3c82bbc4 and main to see the plain 240 of 240 once.
3. If they are not equal: STATE 19:20 as it stands.
4. Then chat-stream-burst on check-wheel-14 (pictures, count) and the pictures of chat-fling-live. Its count is done by KEY apps (8.225, 8.228 of main, 8.231), search-typing too: don't count them again. Then the memory of zoom and chat.

STATE 19:20 UTC, comes before everything below: sticker-grid-fling on check-wheel-14 (3c82bbc4) is equal to main in only 96 of 240 pictures (f32f6cfc). On e45ad74f and 34ec8498 it was 240 of 240. Settle this before the chat scenes.
What I see: your run has 164 painted and 76 idle steps, main's has 163 and 77, and the even steps differ while the odd ones are equal. That looks like stickers whose clock is one step (1/120 s) off. In your COUNT run main itself has 164 and 76. So the phase may depend on when a sticker is loaded during the 30 steps before the recording, that is on the speed of the machine, and then it is no fault of the branch. That is a guess, prove or refute it:
1. shots of 3c82bbc4 and of main, four more times each, in turns, nothing else running. Write the painted/idle numbers and equal steps of every run. Push that table at once.
2. If 3c82bbc4 is off every time and main never: 34ec8498 is good, so try c888aafc, 4e6ab970, f38fae44 and 3c82bbc4 in that order until the first bad one, then look for the cause: which sticker starts one step later, and which call asked for the frame.
3. If both jump now and then: compare only runs with the same phase (163/77 against 163/77) and say how many of 240 are equal there. Say what sets the phase, if it is quick to see.
Then chat-stream-burst and chat-fling-live as planned, on `check-wheel-14`, and the memory of zoom and chat.

STATE 16:25 UTC, comes before everything below: `check-wheel-14` = 3c82bbc4 follows check-wheel-13 with two commits for the fling: f38fae44 (a recorded row owns its photos and hands them over only while a scene is kept, the lookup in the last frame that you were asked to watch is gone) and 3c82bbc4 (a scene is kept only for a change that moves an element or a scroll offset, and not right after a frame that could not have been moved). Rust and Swift were only read: smallest fix if it does not compile, say what it was.
1. Push what you have on check-wheel-13. A scene that is not counted on it yet: skip it, take check-wheel-14 instead.
2. check-wheel-14 against main bed25979, counts and pictures of all 240 steps: media-grid-fling first (wanted: at most 5.252 where main has 5.247), push at once. Which steps still keep a scene? None is expected.
3. search-typing, sticker-grid-fling, chat-fling-live, chat-stream-burst: 240 equal, at most 0.1 % above main in each. A scene above that: the ten functions with the largest difference in one step.
4. Memory (B) after that, main against check-wheel-14. KEY whole does media-grid-zoom, KEY apps the tests.

STATE 15:50 UTC, comes before everything below: `check-wheel-13` = 4e6ab970 answers your list of functions (thank you, it was exactly what the author needed): what a kept scene needs is worked out only while a scene is kept, `replay::moved` is inline again, the cache of `Animations.moves` is no longer written on every miss. It holds the repair of the fling too (check-wheel-9). Rust was only read: smallest fix if it does not compile.
1. If the count of media-grid-fling on check-wheel-9 is nearly there, push it. Everything else on check-wheel-13.
2. check-wheel-13 against main bed25979, counts and pictures of all 240 steps: media-grid-fling, search-typing, sticker-grid-fling, chat-fling-live, chat-stream-burst. Wanted: 240 equal, and at most 0.1 % above main in each (it was +21.6, +0.41, +0.36, +0.1 and +0.1).
3. If fling or stickers stay above 0.1 %: `Stage::replay` first. Since check-wheel-9 every replayed row looks up its photos in the last frame, the author guesses 40 to 60 instructions per row and has a cheaper way in mind.
4. Memory (B) after that, main against check-wheel-13.

STATE 15:10 UTC, comes before everything below: `check-wheel-9` = 34ec8498 is there and holds the repair of the dearer fling, so the two throwaway checks of STATE 15:05 fall away. Cause, found in your frames: the scene sets "picked" with an animation every 6 steps, that opens the carry for two frames, and while it was open a row with photos was painted afresh. Now such a row is replayed and brings its photos along.
1. check-wheel-9 against main: media-grid-fling, count and pictures of all 240 steps. Wanted: at main's 5.25, 240 equal. Push that first.
2. All other steps were 0.035 M (0.8 %) dearer with a closed carry. The functions of one such step (part 104 against main, inclusive and exclusive), the ten largest differences: the author can't see it by reading.
3. Then sticker-grid-fling, search-typing, chat-stream-burst and once more chat-fling-live on check-wheel-9, then memory (B).

STATE 15:05 UTC, a hint for point 1 of STATE 14:55 (thank you for the chat: not dearer, pictures equal). Suspect by reading: Painter.swift:911 of 1ad30384, `if carry.isOpen, !row.pictures.isEmpty { return drawAfresh(...) }`: while the carry is open no row with photos is replayed, and in media-grid-fling every row has photos. Two throwaway checks in one build of check-wheel-8:
a. print for each step of media-grid-fling whether the carry is open and which part of `changes || flies || reopens` in `SceneCarry.begin` opened it (and for `flies`: which caller of `fly(if:)` set it: scroll bar, selection, something else);
b. a switch in the environment that skips line 911: the count of media-grid-fling with and without it. If it is back at main's 5.25, the cause is proven.
Push a and b, then leave the repair to the author of the branch (a commit is being written: the carry opens only when an element of the document flies). Point 3 of STATE 14:55 falls away, go on with the other scenes and memory on check-wheel-8.

STATE 14:55 UTC, comes before everything below. Your finding decides the next step: media-grid-fling is 21.6 % dearer with e45ad74f (5.246 to 6.379, median 4.198 to 6.489, no step moved, 240 full because asked, pictures equal). In a fling nothing flies, so the kept scene must cost nothing there.
1. The cause, with callgrind by inclusive cost of the same step on both sides (steps 12, 60, 236): which functions are new or called more often. Look at: is a scene kept in every frame although no later frame can move it (`carries` true because of the scroll bar that fades), rows recorded or replayed less often than on main (count the replayed rows per step on both sides), photos asked for one by one, `spoilRecording` called more often. Push the answer as soon as you have it, it is wanted before any other scene.
2. The same count of media-grid-fling on `check-wheel-8` = 1ad30384 (the present candidate, check-wheel-6 plus one repair): is it still dearer? If it is not, say which commit between them ended it. From here on use check-wheel-8 in place of e45ad74f for all scenes.
3. If the cause is a small one, repair it on `check-carry-5` on top of check-wheel-8: a frame in which nothing flies does what main does. Then fling, chat-fling-live, sticker-grid-fling, search-typing and chat-stream-burst: counts and pictures, none dearer than the scatter of main.
4. Memory (B) after that.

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
