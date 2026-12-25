# KEY system, results (newest first)

Machine: Ubuntu 24.04 x86_64, 4 cores, Swift from the Docker image `swift:6.2.3-noble`, Rust 1.100.0. "system-0" is 369655e8 (`check-system-0`), "base" is 714606b8 (`check-send-3`).

Orders of STATE 23:40, going on: `check-system-2` = b99f4b14 (check-system-1, check-thread-2 merged in, one painter for all windows, text settings on Windows). Building the package, since 17:55.

## Summary (all seven points done, last code: `check-system-1` = f43eb1fd)

- Compiles on Linux without a fix, types are right for Windows and macOS. f43eb1fd: 898 tests listed, 884 passed, 0 failed, 14 ignored, the ignored X11 test passes by hand, the tests of apart 10 of 10 times.
- X11 and Wayland (headless sway, scale 1, 1.25, 2) work: scroll, resize, menu, hide, cover, full screen, close, two windows, clicks and wheel. Equal pictures in the fling and the search. The zoom, and a few pixels of the chat, differ by one level (two in one step), as KEY thread found before these four commits.
- Two commits: a test for a leak, and a limit for two endless waits. Without it a hidden Wayland window with a driver that has only Fifo keeps the program for ever (shown).
- Not repaired: with the thread a file drag has no picture (7a). On Windows text gets fixed ClearType values (7, point 3, only read).
- Price of 714606b8 with the option off: none in five scenes, memory not higher.
- Memory of the option: 9 MB for the first window, 18 for the second. No wake up more in a still window.
- Off by default is right. For a request see 7.

Not run: anything on Windows or macOS, a graphics card, weston and cage, the Swift tests (also the new one for the option), the fix 8cc6a644 of `check-thread-1` together with this branch.

## 7. Read as the strict maintainer (read, except where a point says measured)

What I would refuse:
1. `host.rs`, about 360 lines, hands on every method of two traits of gpui, about 190, to change five things: on_request_frame, draw, draw_if_changed, schedule_frame and the end of the window. A test reads the source of the fork through `cargo metadata` to see whether a method is missing. Every update of the fork meets this file. gpui is your own fork: one hook there (somebody else presents this window) replaces host.rs, most of backstage.rs and the test. The limit "the fork stays" makes this the price of the branch, so ask before a request is opened.
2. `Pane` is two things in one type: the real window of main (Front) and the pretended window of the thread (Behind). A dozen methods ask `stand()` first. Two types, or see 1.
3. `system/windows.rs` fixes gamma 1.8, contrast 1 and 0.5 and RGB order. gpui reads these from DirectWrite for the machine (direct_write.rs 74 to 77). On a machine with other ClearType settings, or a BGR screen, text looks different as soon as the option is on. `draws_subpixels` is always true there. Has to come from the same place as main's.
4. The drag picture that is lost (7a, measured).
5. A device, an atlas and all pipelines per window (6, measured: 18 MB for a second window with the software driver). One painting thread with one device for all windows is the shape to aim at. Linux starts with `GpuContext::default()` in every open, so the context is not shared although the type is made for that.
6. The zoom differs by one level (3b, 4b, measured, KEY thread is on it).

What could be left out of a first request: `times.rs`, LOOM_APART_TIMES, _STATS, _TICK, _WAIT and `SETTINGS` (measuring only); the split of `Slot::repaint` and `Work::Rest` if the retry were in the painter; the fake compositor in wayland.rs (about 100 lines of test for one order of requests).

Written twice: `Canvas` on Linux and Windows is the same six methods that hand on to a renderer, only `draw` differs. "Cover the parent, take no input, fit, go with the mount" is there three times, but in three languages of three systems, that is the smallest step I would accept. `open` in linux.rs, windows.rs and the empty one in system.rs repeat a signature. The two unsafe crates linux_surface and wayland_window both do raw handles of Wayland, one crate would do.

Does apart/system.rs keep the rule "one shared implementation, every system its smallest step"? The cut is right: Easel, Mount, Open, and everything about pacing is shared. But the Mac has no step. Rule and option disagree there: `--render-thread` does nothing on macOS and says so. Four default methods of Mount (needs_main, main_presented, fit, abandon) exist for Wayland alone.

`loom_host_use_render_thread` says true on Linux although a window may still be painted by main (no subcompositor, no xfixes). It is only visible on stderr. Fine for an option, not for a default.

Conflict to expect: `check-thread-1` (8cc6a644) and this branch both add tests at the same place of apart/tests.rs, apart.rs and host.rs merge by themselves (`git merge-tree`). The fix there is needed here too.

What speaks against turning it on for everybody:
- With the software driver on two cores p99 of the frame time went up and frames were shown later (verify-wall point 5). KEY thread measures whether the new pacing changes that. No machine with a graphics card has run any of this.
- Memory: 9 MB for the first window, 18 for each more (6).
- 4 and 6 above are visible changes, 3 may be.
- Windows was never run, only type-checked. macOS has no step.
- 2 to 14 more sleeping threads per window (X11: 29 to 43 with the software driver, most of them the driver's).
What speaks for it: no wake up more in a still window, equal pictures elsewhere, input, resize, hiding, covering and closing work on X11 and Wayland, and the main thread does half (verify-wall).
My advice: off by default, first request without the Mac only if the maintainers agree with point 1, and before that points 3, 4 and 6.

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

## 4c. Wayland, chat-fling-live at scale 1.25 and 2, all 240 steps
`OUT="1600 1900" wayland.sh chat-fling-live 1.25 ...` and `OUT="2200 2900" ... 2 ...`, same three runs. Off against off 240 of 240 at both. On against off: 1.25: 217 equal, 23 (187 to 209) differ in at most 25 pixels by one level. 2: 108 equal, 132 differ in at most 53 pixels by one level. No step differs by more than one level. At 1.25 the pixels lie inside a photo, so this looks like the effect of the shared atlas from the zoom. The other three scenes were not run at these scales.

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

## 3c. X11, the change of size on film: no black
`resize.sh sys r-off` and `resize.sh sys r-on --render-thread`: 24 new sizes, 100 ms apart, 4 s of the X server at 60 frames per second. In both runs 0 black pixels inside the window in all 240 film frames, all 25 sizes seen and no size that was never asked. It cannot show whether the child follows the parent a frame late, because there is no window manager that draws a frame.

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
| media-grid-zoom, mean of 3 runs each | 4.285 (4.288, 4.285, 4.282) | 4.276 (4.280, 4.276, 4.271) | -0.009 | 39.37 | 39.36 |

The limit is 0.05: passed, no scene costs more.

Peak memory of 714606b8, `CORES=0,1,2,3 times.sh SCENE 5 base send base+`, five runs each in turns, median [min to max], MB:

| scene | base | send | base again |
|---|---|---|---|
| chat-fling-live | 247.9 [247.5 to 248.4] | 246.1 [245.6 to 246.8] | 248.4 [247.9 to 248.8] |
| chat-glass-chrome | 233.9 [233.3 to 241.0] | 231.6 [231.4 to 232.1] | 234.0 [233.3 to 234.4] |

Not higher, about 2 MB lower, why was not looked at.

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
