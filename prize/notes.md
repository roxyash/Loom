# KEY notes: the zoom port with cheap change frames

Branch `check-notes-0` = 96373ede, on top of 3d4908ee (`check-carry-1`), on main 82acdb12. Never compiled, neither Rust nor Swift. Read prize/carry.md first: background, notes of the author, expected full frames, the order of the tests. Session KEY carry works on 3d4908ee at the same time: you do NOT repeat its suites of 3d4908ee. Fixes go to `check-notes-1` and following; if `check-carry-2` exists, look whether it has a fix you need.

What is new: a painted frame only writes one flat list of notes about its parts; the motions, places, clips and curves are worked out in the first frame that moves the scene. An element that rests, is not clipped and is not a leaf writes no note.

1. Compile (debug with tests, Release). Then `cargo test --lib --features capture` in Devkit/gpui: the tests of stage/carry.rs were rewritten with the code, so a failure can be the test as well as the code; give the panic line. Then SceneCarryTests and the complete LoomDesktop suite.
2. Release packages: main (82acdb12), carry (3d4908ee), notes (96373ede or your fixed state).
3. `pair.sh media-grid-zoom 26,64,140 main main+ carry notes`: all 240 steps, with the number of m.
4. `count.sh` media-grid-zoom for the three packages, main twice. Report for each: mean of all 240 steps, the 10 change frames (steps 2, 26, 50, 74 and so on: take the 10 dearest of main), the first moved step after each of them, p99 (third largest), max. The change frames get cheaper and the step after them dearer, so look at mean, p99 and max together.
5. The goal: mean far under main, and change frames, p99 and max NOT above main. If they are above, split one change frame of main and of notes by inclusive cost (`--dump-line=no`, tools/cg.py; keep the files of steps 26 and 27) and name the functions that make the difference. Remove the largest avoidable part if you can do it without changing a picture, one commit for one idea, count again.
6. Then the same comparison for media-grid-fling, chat-fling-live, sticker-grid-fling and search-typing: counts and pictures, no scene dearer than the scatter of main.
