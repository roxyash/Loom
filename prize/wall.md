# KEY wall: painting and presenting on a second thread, chat, stickers, fling and search

Branch `check-wall-main` (9b9f882e, on main fe095f75, pinned gpui fork unchanged). LOOM_FLIGHT=7 in the environment switches the thread on, without it the program is main. After stage::end the changed frame goes through a channel of 1 to the thread "loom-render", which runs a headless gpui App with the same text system and draws with its own WgpuRenderer on the X window. Only the main thread gets cheaper, not the sum of all threads: it serves the condition "main-thread CPU", not "frame time".

Known on arm64, media-grid-zoom: 240 of 240 pictures equal, 304 of 304 jobs presented, main thread 11.34 to 9.93 M per step. 9b9f882e also sends turned, blended and tiled shapes as plain data. It has never been compiled: fix what does not compile with the smallest change (`check-wall-1`) and say what it was.

1. `prepare.sh origin/check-wall-main wall` (the branch has a mark of its own under the same name; look at how prepare.sh deals with it).
2. Counts, with and without LOOM_FLIGHT=7: media-grid-zoom, chat-fling-live, sticker-grid-fling, media-grid-fling, search-typing.
3. Pictures of all 240 steps in the same scenes: off, off again, on. The window itself is drawn by the thread: check that the picture tool really reads what the thread has shown; if it reads the inner window, take the picture from the X server (XGetImage or import) at the same step instead, and say so.
4. All threads together: instructions per step of the whole process with and without the thread (run of 240 steps minus run of 1 step, divided by 239). Every presented frame must be there: count jobs sent and presented.
5. CPU time of the process and of the main thread, frame p95 and p99 as tools/arena reads them, peak memory: 5 rounds in turns, off, on, off again, pinned to the same cores with taskset. Give the scatter of off against off; a difference inside it is no result.
Pass: main thread at least 1.0 M less in the chat, pictures equal, whole process and memory not worse than the scatter. Fail: under 0.5 M less or pictures different for a reason that cannot be repaired. Then say why and stop.

## Corrections by the author of the branch (read these before the first build)
1. The thread needs TWO variables in every run: `wall:SCENE:LOOM_FLIGHT=7:GPUI_RENDERER=cpu`. Without the second one the inner window keeps its own GPU renderer on the same X window: a second swap chain, wrong memory, wrong pictures. The other side is `wall:SCENE` as it is.
2. `cargo --locked` will stop: Devkit/gpui/Cargo.lock lacks the new local crate loom_x11_surface. First `cd Devkit/gpui && cargo fetch`, check that the lock gains only that one package, commit it as `check-wall-1` and give that commit to prepare.sh. prepare.sh sees the mark of the branch and skips its own.
3. tools/pair.sh is WRONG for this branch: it reads the inner window, which never draws after the start. Use `tools/window.sh` (reads the X server) for ALL runs of a comparison, off, off again and on: `window.sh SCENE wall wall+ wall:LOOM_FLIGHT=7:GPUI_RENDERER=cpu:LOOM_APART_WAIT=1:LOOM_APART_STATS=1:LOOM_APART_LOST=1`.
4. LOOM_APART_WAIT=1 (main waits until the thread has shown the frame) is for pictures only, never for counts or times.
5. LOOM_APART_STATS=1 prints `apart-job N presented M`, at the end M must be N. LOOM_APART_LOST=1 prints `apart: N effect items left out` when a glass shape was dropped; any such line means that the pictures of that scene cannot pass.
6. All threads together: callgrind with --separate-threads=yes, the sum of ALL cg files, --frames 240 minus --frames 1, both sides with LP_NO_RAST=1. Not through count.sh, because reap.py keeps thread 01 only.
7. Times: tools/hold has to run beside the program there too, there is no window manager and so no focus. LOOM_APART_TIMES=1 prints `shown STEP us`; for the same line without the thread set LOOM_FLIGHT=8 instead of nothing. Main-thread CPU = the sum of stages.cpuMs per step, all threads = processMs / frames, memory = peakMegabytes. frameMs is only the Swift part and hardly shows the thread.
