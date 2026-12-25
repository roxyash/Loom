# KEY send: finished frames can go to another thread, and what that costs when nobody sends them

Branch `check-send-0` = 202c13e5, one commit on the zoom candidate e45ad74f (`check-wheel-2`), Rust only in Devkit/gpui: frames, text blocks and turned pictures use Arc instead of Rc, glass and pictures keep their gpui part with the thread that paints, two compile-time checks. Never compiled. No thread is started yet, so nothing may change: not the picture, not the cost. It is the first step of the second thread (prize/wall.md), and every system pays for it, also those that never get the thread.

1. Compile, fix what doesn't (check-send-1, one commit per cause). `cargo test --lib --features capture`. The carry tests must run too. Push at once.
2. Packages of e45ad74f and of the last state.
3. Counts of the main thread, e45ad74f twice, then the change: media-grid-zoom, media-grid-fling, chat-fling-live, sticker-grid-fling, search-typing. Mean, p99. The limit is 0.05 M per step in every scene. Above it: which function pays (callgrind by inclusive cost), and can it be avoided, for example an Arc that is cloned once per frame and not once per shape?
4. Pictures of the same five scenes, all 240 steps, byte for byte, also with glass on the screen (chat-glass-chrome) and with a turned picture.
5. Peak memory of media-grid-zoom and chat-fling-live, five runs of each side in turns.
6. The complete LoomDesktop suite.
7. Read it as a strict maintainer: is anything here not needed for sending a frame, does a name mislead, can a deadlock or a leak come out of the shared parts (who drops the last Arc of a texture, on which thread)?
