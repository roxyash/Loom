# KEY system, results (newest first)

Machine: Ubuntu 24.04 x86_64, 4 cores, Swift from the Docker image `swift:6.2.3-noble`, Rust 1.100.0. "system-0" is 369655e8 (`check-system-0`), "base" is 714606b8 (`check-send-3`).

## 7a. Finding: with the thread, a file drag has no picture
`drag.sh sys drag-off` and `drag.sh sys drag-on --render-thread` (f43eb1fd, X11, demo/shelf.loom with two files put in): a row is pressed and pulled inside the window. Off: a picture of the row follows the pointer, as Devkit/desktop/README.md promises. On: the drag runs, the picture is not there (pictures/drag-off-before_off-held_on-held.png). Cause, read in the code: `Carried` in drag_out.rs is a view of GPUI, painted into the window of main, and the child lies above it. The scene of Loom does not have it. The same must be so on Wayland and Windows, not tried. Nothing else is painted outside the scene in screen_view, as far as I read. Not repaired: the picture has to become an item of the scene, which touches the path without the thread too.

## 6. A still window: no wake ups, 9 MB for the first window, 18 MB for the second
`still.sh sys SECONDS x11|wayland TAG [--render-thread]`, library f43eb1fd, tools/hand.loom, 900x700, software driver. Wake ups = voluntary context switches of all threads over 60 s, one run each: X11 64.7 per second off, 64.7 on; Wayland 2.0 off, 2.0 on. The painting thread and the X11 listener have none. (The 63 per second on X11 are the main thread's and are there without the option.)

Private memory (Pss_Anon) after 10 s, three runs each, the six kinds side by side:

| | off | on | more |
|---|---|---|---|
| X11, one window | 36.0 to 36.1 MB | 45.0 to 45.2 | 9.1 |
| Wayland, one window | 35.7 to 36.2 | 45.0 to 45.1 | 9.1 |
| X11, two windows | 36.6 to 37.2 | 63.9 to 64.1 | 27.3 |

So a window costs 0.5 to 1 MB today and about 18 MB more with the thread, because every window makes its own device, pipelines and atlas. Peak resident memory: +9 to 12 MB on X11, +15 to 21 on Wayland, +27 to 30 with two windows. A real graphics driver was not here.

## 5. Two waits without a limit: yes, one hangs for ever, repaired
`stuck.sh PKG TAG NAME=VALUE` on a headless sway: scroll, hide the window (scratchpad), four new sizes from the compositor while hidden, close.

| library | driver mode | hidden: the thread is in | program ends |
|---|---|---|---|
| 369655e8 | Mailbox (default) | its own wait | 0.1 s |
| 369655e8 | Fifo (`MESA_VK_WSI_PRESENT_MODE=fifo`) | poll without a limit, in vkQueuePresent | never, killed after 13 s |
| f43eb1fd | Mailbox | its own wait | 0.1 s |
| f43eb1fd | Fifo | the same poll | 2.0 s |

Stack of the hanging program: logs/stuck/sys0-fifo.bt, main in JoinHandle::join from Link::drop, loom-render in wl_display_dispatch_queue from NativeSwapchain::present. Without the four sizes it ended at once also with Fifo, since main sends no frame to a hidden window. linux.rs asks for Mailbox on Wayland and takes Fifo only when the driver has no Mailbox, so this needs such a driver.

Repair, f43eb1fd on `check-system-1`: the thread holds one end of a channel. Link::start waits at most 5 s for the renderer, Link::drop at most 2 s for the end. After that the window goes and the thread stays behind: on X11 and Windows the child window is destroyed as before, on Wayland only its place in the window goes and the surface stays, because the driver still uses it (`Mount::abandon`). A test with a painter that stays in a drawing covers the close. The limit of the start is only read, no test, I found no way to make a driver hang there.

## 4b. Wayland, all 240 steps at scale 1
`wayland.sh SCENE 1 sys sys+ sys:LOOM_APART=1:LOOM_APART_WAIT=1:LOOM_APART_STATS=1` (f43eb1fd, headless sway, whole output by grim, PNG byte for byte).

| scene | off against off | on against off | jobs = presented |
|---|---|---|---|
| media-grid-zoom | 240 equal | 6 equal, 234 differ, by one level (every 8th step looked at) | 307 |
| media-grid-fling | 240 equal | 240 equal | 316 |
| search-typing | 240 equal | 240 equal | 361 |
| chat-fling-live | 240 equal | 238 equal, 121 and 122 differ | 280 |

The same as on X11, so what differs does not come from the system step.

## 4a. Wayland, the list by hand at scale 1, 1.25 and 2: equal
`handw.sh sys TAG SCALE [--render-thread]`, f43eb1fd, headless sway (pixman, a virtual pointer from tools/vptr.c), pictures of the output by grim, on against off after each step: 0.2 s after the window appeared (the first frame is there, not black), start, click, wheel, five sizes during a wheel scroll, menu, menu closed, hidden, shown again, full screen, back, second window, first closed after a wheel burst. 0 different pixels in 12 of the 13 pictures at all three scales. After the wheel 81, 102 and 320 pixels differ by at most 3 levels: the scroll bar fades out at that moment. Taken 0.3 s and 2.3 s later it is the same in three runs off and three on, so no last frame is lost. The program ends with rc 0. Closing: 39 to 51 ms with the thread, 6 to 12 ms without, one run each.
Weston, cage and a real compositor with a graphics card were not tried.

## 3b. X11, all 240 steps
`window.sh SCENE sys sys+ sys:LOOM_APART=1:LOOM_APART_WAIT=1:LOOM_APART_STATS=1` (f43eb1fd, main's window with the wgpu renderer too).

| scene | off against off | on against off |
|---|---|---|
| media-grid-zoom | 240 equal | 6 equal, 233 steps by one level, step 75 by two, at most 3245 pixels (step 108) |
| media-grid-fling | 240 equal | 240 equal |
| search-typing | 240 equal | 240 equal |
| chat-fling-live | 240 equal | 107 equal as the script runs it, 238 with the focus at the same step, see below |

Zoom: the numbers of KEY thread for 92c876b0 to the pixel, so the four commits of this branch add nothing. The cause is left to KEY thread.

Chat, 107 equal: only the moving dust over a hidden text differs. It is not a fault of the drawing. The dust has a clock that runs while the window is active (`dustClock` in Painter.swift). hold.c gives the focus from outside, and the thread needs time to open its renderer in the first frame. Logged through `loom_host_active`: off is inactive in the first frame and active from step -29, on is active from its first frame. With "active" fixed on both sides (tools/shot-active.c) 238 of 240 are equal, step 121 with 1 and step 122 with 9 pixels by one level, again the numbers of KEY thread. Asking for the focus every 10 ms instead of 200 did not help.

## 3a. X11, the list by hand: equal in all 12 pictures
`hand.sh sys off` and `hand.sh sys on --render-thread` (library of f43eb1fd = 369655e8 plus a test and the time limit of point 5, program of 369655e8; an earlier state of this file said 369655e8, that was wrong: two builds shared a target folder and the later library was copied, Xvfb without a window manager, software driver, document tools/hand.loom), pictures of the whole screen, compared pixel by pixel after each step: start, click on a button, wheel, five new sizes during a wheel scroll, right click with a menu drawn by the document, menu closed, window unmapped, mapped again, covered by another window, uncovered, second window opened, first window closed right after a wheel burst. 0 different pixels in all 12. The click counts up and the wheel scrolls, so the child does not take them. The child has the size of its parent after the five sizes. Closing: 82 ms with the thread, 33 ms without, one run each. What is on the screen DURING the change of size was not looked at.

## 2b. macOS: compiles, types only
`scripts/mac.sh` = `cargo check --locked --lib --target aarch64-apple-darwin` with `--features desktop` and with `--tests --features capture`: 0 errors, no Apple SDK needed. The thread has no step for the Mac, so only the shared part is checked.

## 2. Windows: compiles as it is, types only
`scripts/win.sh TREE NAME ARGS`: `cargo check --locked --lib --target x86_64-pc-windows-msvc`, RC = llvm-rc-18, CC = clang-cl-18 (Ubuntu packages), no SDK, debug, placeholder shaders. The four runs, 714606b8 and system-0, each with `--features desktop` and with `--tests --features capture`: 0 errors in all four, the same 15 warnings in all four, none in apart. system/windows.rs is in the dependency list of the checked crate. Nothing was linked or run on Windows: the two tests in windows.rs and the behaviour of the child window are only read.

## 1d. Price of 714606b8 in the main thread, option off, M instructions per step (mean of 240)
`count.sh base:SCENE send:SCENE`, base = e45ad74f, send = 714606b8, the same Swift program, one run each.

| scene | base | send | send - base | p99 base | p99 send |
|---|---|---|---|---|---|
| chat-fling-live | 8.240 | 8.231 | -0.009 | 29.20 | 29.20 |
| sticker-grid-fling | 8.404 | 8.403 | -0.001 | 18.14 | 18.13 |
| chat-glass-chrome | 4.888 | 4.881 | -0.007 | 16.33 | 16.34 |
| nested-cards | 8.445 | 8.442 | -0.003 | 23.50 | 23.52 |

The limit is 0.05. media-grid-zoom follows, its photos arrive at another step in every run.

## 1b. Linux: tests pass, no fix needed
- `testbin` of 1a over 3 processes (`scripts/shards.sh`): 896 listed, 882 passed, 0 failed, 14 ignored.
- The ignored X11 test, `GPUI_TEST_ISOLATED_DISPLAY=$DISPLAY testbin --ignored apart::system` with a private Xvfb: 3 of 3 runs pass.
- Lock file of Devkit/desktop/Tests/lifecycle: `cargo metadata --locked` accepts it.

## 1c. The three ignored tests of 645efefa
| 645efefa | says the same in 714606b8 |
|---|---|
| an_image_goes_when_the_last_owner_is_on_another_thread | painter::an_image_goes_even_if_another_thread_lets_go_last |
| a_picture_that_one_thread_has_read_can_be_painted_on_another | painter::every_thread_that_paints_a_bitmap_gets_its_pixels |
| an_effect_goes_when_the_last_owner_is_on_another_thread | none for an effect, so brought over: glass::an_effect_goes_even_if_another_thread_lets_go_last, 3443659d on `check-system-1` |

All three pass. The two that say "goes" fail when `Made::sweep` does nothing (tried by hand), so they do show the leak. The entry goes with the next sweep of the painter, not at once.

## 1a. The Rust library compiles on Linux
system-0 compiles as it is, no fix: `cargo test --locked --lib --features capture --no-run` in Devkit/gpui. The lock file of Devkit/gpui is right (--locked).
