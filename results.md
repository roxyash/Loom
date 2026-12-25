# KEY system, results (newest first)

Machine: Ubuntu 24.04 x86_64, 4 cores, Swift from the Docker image `swift:6.2.3-noble`, Rust 1.100.0. "system-0" is 369655e8 (`check-system-0`), "base" is 714606b8 (`check-send-3`).

## Where this session stopped (25 December, the round is closed)
Proven:
- `check-system-1` = f43eb1fd: works on X11 and Wayland, the endless wait at closing is shown and has a limit.
- `check-system-2` = b99f4b14, on top with check-thread-2 = 6f0a8442 merged: one painter and one device for all windows, a second window costs 0.5 MB instead of 18.7. Pictures equal in all 240 steps of five scenes on X11. When the painter dies, main takes the window back on both systems.
Open:
- `check-thread-3` = f1624707 of KEY thread is not merged here, both change apart.rs, expect conflicts.
- A file drag has no picture with the thread (7a), unless check-thread-3 has it: not looked at.
- Windows was only type-checked, the Mac has no step (12 says which one), no graphics card has run any of it.
- Two windows that move at once on one painter: no times.
- One new unsafe block for the text on Windows (b99f4b14), somebody has to say yes or leave the commit out.
Next step: merge check-thread-3 into check-system-2, then a run on real Windows and on a machine with a graphics card.
Nothing of this session is running and no code is left unpushed.

## Orders of STATE 23:40, `check-system-2` = b99f4b14
check-system-1, then a merge with check-thread-2 = 6f0a8442 (10338694), then two commits: 4ae92a20 one painter and one device for all windows, b99f4b14 the text settings on Windows. 904 Rust tests listed, 890 passed, 0 failed, 14 ignored, the tests of apart 8 of 8 times. Types right on Windows for each of the two commits (`--features desktop` for the first, `--tests --features capture` for the second).

Pictures, X11, all 240 steps, `window-active.sh SCENE one one+ one:LOOM_APART=1:LOOM_APART_WAIT=1:LOOM_APART_STATS=1` (b99f4b14, "active" fixed on all sides, see 3b): media-grid-zoom, media-grid-fling, search-typing, chat-fling-live and sticker-grid-fling each 240 of 240 equal byte for byte, off against off and on against off. Jobs sent = presented: 306, 315, 360, 280, 489. The one level of 3b is gone with check-thread-2. Wayland was not repeated with all steps, only by hand.
A still window over 60 s, one run each: 64.7 wake ups per second on X11, 2.0 on Wayland, 127.5 with two windows on X11 (126.9 without the option in 6), none of them from the painter.

## 8. Order 1: one painting thread with one device for all windows
What gpui offers: `GpuContext` on Linux is an Rc, so it can be shared between windows of ONE thread only, and gpui does that on main. It holds the device and the pipelines, the atlas stays one per window. `D3D11Session` on Windows can be cloned and gives the renderers of all windows one device. On the Mac the pipelines are shared per thread. So the way is one thread, not one device handed around.

The bound, before the code: a second window costs 0.7 MB when main paints both (X11, wgpu), 18.7 with a thread per window. So about 18 of the 18.7 MB can go. The 9 MB of the first window are the device of the thread beside main's own, they stay as long as main's window makes a device too. With `GPUI_RENDERER=cpu`, where main makes none, the first window costs 26.7 MB more (9.7 to 36.4), the second 18.6.

Private memory (Pss_Anon) in MB, X11, software driver, `still.sh PKG 3 x11 TAG --render-thread`, three runs each, side by side:

| | one window | two windows | the second costs |
|---|---|---|---|
| a thread per window, 10338694 | 45.0 to 45.5 | 63.8 to 63.9 | 18.7 |
| one thread, b99f4b14 | 45.1 to 45.5 | 45.5 to 46.1 | 0.5 |
| option off, b99f4b14 | not run | 36.5 to 36.8 | |

Threads of the program with two windows: 59 to 48. Peak resident memory with two windows: 197 to 198 MB before, 177 to 180 after.

How: `Studio` on main holds the thread as long as a window has a link. Every window is a `Room` with its own slot, the slots ring one `Bell`. The kept pictures of groups and the enlarged photos are swapped per window, as `panes` does on main. The step of the system is small: a weak thread local on Linux and on Windows.

What it costs, so that nobody is surprised:
- A window whose picture hangs in the driver holds up all others. Therefore Wayland without Mailbox gets no thread now: main paints, stderr says so (`offers_mailbox`). Only the case that Mailbox is there was run. MESA_VK_WSI_PRESENT_MODE=fifo forces Fifo behind the back of that question, so with it the hang is still there and ends after 2 s as in point 5 (one-fifo: 2.0 s, one-mailbox: 0.1 s). A window that opens later gets a fresh thread, tested.
- A painter that panics ends the thread for all windows, main paints them all then. Tested in Rust.
- Two windows that move at the same time share one core for the painting. Not measured. With one Fifo surface each and two screens with different rates the slower one may set the pace, as gpui has it on main today. Not measured either, no graphics card here.
By hand (3a and 4a again with this library): X11 12 of 12 pictures equal to off, Wayland 12 of 13, the 13th is the scroll bar that fades.

## 9. Order 2: text on Windows
`Smoothing::of_the_system` reads gamma, both contrasts and the order of the subpixels from the rendering parameters of DirectWrite, the calls of direct_write.rs 67 to 81. No fixed number is left. ONLY TYPE-CHECKED, never run on Windows.
gpui keeps its own reading private and the crate dwrote has no safe function for it, so this is one new `unsafe` block of ten lines. It goes against the limit "no new unsafe code"; I put it in `windows_shell`, where the repository keeps such calls. If that is not wanted, b99f4b14 can be left out alone, 4ae92a20 has the old numbers.

## 10. Order 3: Front and Behind as two types: left as it is
Counted: PlatformWindow has 65 methods without a default. A type of its own for Behind has to write them all, about 40 of them on Linux, one line each, beside the 14 that differ. What would go is 14 questions to `stand()`, on lines that stay, and about 15 lines of `Side`. So about 60 lines more, not fewer.

## 11. Order 4: what goes out before a first request
The branch adds 2803 lines to 714606b8, lock files not counted. Out go:
- `times.rs`, 63 lines, with LOOM_APART_TIMES and _STATS
- LOOM_APART, _WAIT, _TICK, `Settings`, `setting`, `is_set`, `is_timed` in apart.rs, and the lines that call times.rs in apart.rs, host.rs, room.rs, slot.rs (`shown`) and window.rs (`began`, `ticked`): about 50 lines, counted by reading
- the fake compositor of wayland.rs with the one test that uses it: 103 lines
- after KEY thread's point 1 `took`, `is_painting` against a tick and TICK
About 2590 lines stay, about 800 of them tests. The largest piece is host.rs with 330 lines without its test, then backstage.rs with 170, both the price of the fork that stays.

## 12. Order 5: the smallest step for the Mac (read only, nothing compiled or run)
Paths: `metal_renderer.rs` = gpui_renderer_metal/src, `window.rs` and `drawable_request.rs` = gpui_platform_macos/src of the pinned fork e66a0f5.

Which surface: a CAMetalLayer of its own, put as a sublayer above main's.
- Main's own layer is not reachable. `MacWindow` keeps its renderer private, `make_backing_layer` (window.rs 3923) hands the layer only to AppKit, and `PlatformWindow` gives out no more than the NSView (`window_handle`, window.rs 2835). One could ask the view for its layer, but main's renderer goes on setting drawableSize (`set_frame_size`, window.rs 3934), presentsWithTransaction (3831, 3842, 3977, 3988) and opaque on it, and it fetches drawables of it ahead on a worker (drawable_request.rs 220 to 262). Two owners of one layer is what the other systems avoid as well, so the same shape: a child above, main paints nothing.
- Presenting a CAMetalLayer from another thread is allowed by Metal, and the fork itself calls nextDrawable off main (`unsafe impl Send for Layer`, drawable_request.rs 48).

What is public in the fork: everything the Easel needs. `MetalRenderer::new(pool, transparent, use_display_p3)` (metal_renderer.rs 275) makes a layer, a device and a renderer, `from_layer` (289) takes a layer that exists, `layer()` (551), `sprite_atlas` (562), `gpu_specs` (574), `supports_backdrop_effects` (568, always true), `set_presents_with_transaction` (589), `update_drawable_size` (596), `draw` (621). gpui_renderer_metal is a dependency of Devkit/gpui on the Mac already. Pipelines are shared between the renderers of one thread by a weak thread local (424 to 430), so one painter for all windows, as on `check-system-2`, gets that without a line of code. The atlas stays one per renderer.
What is missing: `draw` returns nothing. When nextDrawable gives none (728 to 735, after about a second) it writes to the log and returns, so the Easel would have to say Presented for a picture that was not shown. Two ways without the fork: count `FrameEvent::Presented` of the public `observer` (238), or ask the layer for a drawable first and hand it to `draw_with_drawable` (631), which gives a real Deferred. The second is smaller.
Subpixels: false, gpui on the Mac draws gray text.

The change of size without a torn frame:
- gpui does it with a transaction: AppKit calls `display_layer` (window.rs 3972), the renderer is switched to presentsWithTransaction, draws, waits for older frames (metal_renderer.rs 707 to 712), commits, waits until scheduled and presents inside the transaction of main (784 to 787).
- With the thread the frame of the new size comes from another thread. presentsWithTransaction there ties the picture to the transaction of the thread that presents, not to main's, so the switch alone does not help. The smallest right way with the parts of this branch: `Mount::fit` on main sets the frame of the sublayer with actions off, `Link::send` already waits up to 100 ms for the frame of a new size, and both happen inside AppKit's resize callback, so the transaction of main ends after the frame was presented. Until the drawable of the new size is there, contentsGravity topLeft keeps the old picture unstretched, as main's view does (window.rs 1333). If the 100 ms run out, one frame shows the old picture with a strip of the window's background. Whether the two really land in the same refresh has to be seen on a Mac, I can't tell it from reading.
- `fit` must turn off the autoresizing mask that `configure_layer` sets (300 to 325), otherwise AppKit stretches the layer before the thread knows. contentsScale has to be set as well.

Input: a sublayer has no view, so it takes no events. The point about input is empty on the Mac, `Mount` needs only fit and the removal.
`needs_main`: false. main_presented and abandon: the defaults. A layer that is still used by the thread is kept alive by its retain count.

What it costs:
- New unsafe: getting the NSView out of the raw handle, addSublayer, and a Send wrapper for the layer (CAMetalLayer is not Send in objc2, the fork wraps it too). About 40 lines in a small crate like linux_surface, and about 60 lines `system/macos.rs`: open, Canvas, Mount. That is a guess from the size of the Linux files.
- Against the rule "no new unsafe code" of the limits, as linux_surface was. The maintainers have to agree once for all three.
- `--render-thread` then has to be told apart from the Mac app: README says the Mac app draws its documents with LoomUI. LoomDesktop itself runs on the Mac with gpui, and that is where the option would work.

Open and only visible on a Mac: the order of the layer against native views (gpui puts them beneath its own layer and makes it transparent, 696 to 703, so with a child above they would vanish), direct to display presentation with two layers, and a window on two displays.

## 13. STATE 18:50: when the painter ends, on real windows
`after.sh crash x11` and `after.sh crash wayland`: b99f4b14 plus a throwaway line that panics when a file exists (scripts/crash.sh). Scroll, panic, one wheel step, uncover (X11: another window over it, Wayland: hidden and shown), a click, the wheel. The five pictures are equal to those without the option, pixel for pixel, on both systems. On X11 the child window is gone (0 children). So main paints again and nothing dead stays above it. The step in which it panics was followed by a frame of its own here; that nobody wakes main when no frame follows is KEY thread's point 4.

## Summary of the first seven points (code: `check-system-1` = f43eb1fd)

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
