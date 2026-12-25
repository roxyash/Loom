# KEY wall: painting and presenting on a second thread, chat, stickers, fling and search

Branch `check-wall-main` (9b9f882e, on main fe095f75, pinned gpui fork unchanged). LOOM_FLIGHT=7 in the environment switches the thread on, without it the program is main. After stage::end the changed frame goes through a channel of 1 to the thread "loom-render", which runs a headless gpui App with the same text system and draws with its own WgpuRenderer on the X window. Only the main thread gets cheaper, not the sum of all threads: it serves the condition "main-thread CPU", not "frame time".

Known on arm64, media-grid-zoom: 240 of 240 pictures equal, 304 of 304 jobs presented, main thread 11.34 to 9.93 M per step. 9b9f882e also sends turned, blended and tiled shapes as plain data. It has never been compiled: fix what does not compile with the smallest change (`check-wall-1`) and say what it was.

1. `prepare.sh origin/check-wall-main wall` (the branch has a mark of its own under the same name; look at how prepare.sh deals with it).
2. Counts, with and without LOOM_FLIGHT=7: media-grid-zoom, chat-fling-live, sticker-grid-fling, media-grid-fling, search-typing.
3. Pictures of all 240 steps in the same scenes: off, off again, on. The window itself is drawn by the thread: check that the picture tool really reads what the thread has shown; if it reads the inner window, take the picture from the X server (XGetImage or import) at the same step instead, and say so.
4. All threads together: instructions per step of the whole process with and without the thread (run of 240 steps minus run of 1 step, divided by 239). Every presented frame must be there: count jobs sent and presented.
5. CPU time of the process and of the main thread, frame p95 and p99 as tools/arena reads them, peak memory: 5 rounds in turns, off, on, off again, pinned to the same cores with taskset. Give the scatter of off against off; a difference inside it is no result.
Pass: main thread at least 1.0 M less in the chat, pictures equal, whole process and memory not worse than the scatter. Fail: under 0.5 M less or pictures different for a reason that cannot be repaired. Then say why and stop.
