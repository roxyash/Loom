# KEY send: finished frames can go to another thread, and what that costs when nobody sends them

STATE 21:10 UTC: the price of check-send-3 is settled (verify-send f6435b4b: nothing measurable, pictures equal in seven scenes). Two things are open, in this order, but only if KEY thread finds that the second thread is worth it: (1) a scene with ONE large turned picture (a photo of at least 2000 x 1500 in a layer that turns for 60 steps), peak memory and M per step of e45ad74f against 714606b8, because `painter::image` clones the pixels as long as it is shown; (2) the complete Swift suite on check-send-3, compared with e45ad74f.
Done since (verify-send 5a40ad94): point (2), the complete Swift suite, nothing new fails. Only point (1) is open.

STATE 14:16 UTC, first thing to do now: the author answered your section 7 with `check-send-3` = 714606b8, on check-send-1 (fe30cc92 points 1, 2, 3, 7, 8; d34d084a point 4; 714606b8 point 5). One rule: a frame is plain data and owns everything it paints, the painting thread makes gpui's form of it for itself. Nobody has compiled it.
a. Compile, `cargo test --lib --features capture`, all in Devkit/gpui. Smallest fixes as commits on `check-send-4`.
b. Your three tests of check-send-2 for points 1 to 3 on top of it. The test `a_picture_is_painted_on_the_thread_that_takes_its_pixels` described the old behaviour: it goes.
c. Read the three commits as the strict maintainer again: is each of your points really closed, is anything new wrong?
d. The price. Counts of the main thread and peak memory (VmHWM, five runs in turns) of base e45ad74f against check-send-3 in media-grid-zoom, chat-fling-live, sticker-grid-fling. The author expects from reading: effect pixels twice in main memory with a GPU (up to 33.5 MB for one turned picture) and each glass program decoded twice. Memory is one of the four goals of the issue, so a rise is a reason to change the way.
e. `check-late-0` = 39928b99 (2 files, on main e1558cb1): compile it, run its test, count chat-fling-live beside main. Expected: the one step of about 130 M is gone and the start is dearer.
No hurry (Loom #3576: speed work waits until the app runs on Linux and Windows): be right instead of fast. Never open a pull request.

Branch `check-send-0` = 202c13e5, one commit on the zoom candidate e45ad74f (`check-wheel-2`), Rust only in Devkit/gpui: frames, text blocks and turned pictures use Arc instead of Rc, glass and pictures keep their gpui part with the thread that paints, two compile-time checks. Never compiled. No thread is started yet, so nothing may change: not the picture, not the cost. It is the first step of the second thread (prize/wall.md), and every system pays for it, also those that never get the thread.

1. Compile, fix what doesn't (check-send-1, one commit per cause). `cargo test --lib --features capture`. The carry tests must run too. Push at once.
2. Packages of e45ad74f and of the last state.
3. Counts of the main thread, e45ad74f twice, then the change: media-grid-zoom, media-grid-fling, chat-fling-live, sticker-grid-fling, search-typing. Mean, p99. The limit is 0.05 M per step in every scene. Above it: which function pays (callgrind by inclusive cost), and can it be avoided, for example an Arc that is cloned once per frame and not once per shape?
4. Pictures of the same five scenes, all 240 steps, byte for byte, also with glass on the screen (chat-glass-chrome) and with a turned picture.
5. Peak memory of media-grid-zoom and chat-fling-live, five runs of each side in turns.
6. The complete LoomDesktop suite.
7. Read it as a strict maintainer: is anything here not needed for sending a frame, does a name mislead, can a deadlock or a leak come out of the shared parts (who drops the last Arc of a texture, on which thread)?
