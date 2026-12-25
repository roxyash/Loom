# LoomDesktop: a box right under an opaque photo is not drawn

Branch `check-ready-boxes`, three commits on 5985f907.

## What and why
A photo in a grid has a plain box behind it for the time before it arrives. The box was drawn in every frame, also when the photo covers it. With a software driver every one of these pixels is filled twice.

## How it works
1. Whether a picture is opaque is asked of whole blocks of 1024 pixels with one AND per pixel. For a picture of 1280 x 720 that is 0.83 M instead of 5.5 M instructions. The answer is kept by the id of the picture, as before.
2. A box is left out when the item right after it is a photo with the same clip, without round corners, with full opacity and without a clear pixel, and when every device pixel of the box belongs to the photo. The edges are rounded by the same rule that gpui uses for both, so the picture cannot change. A photo that finds no place in the atlas is not drawn, so it hides nothing from then on. In the one frame in which that happens for the first time the box is missing too.
3. The walk over all photos after a frame does less for those that rest: a photo that is not shown and has nothing left to give back is only counted. What is given back, and when, stays the same.

Shared part: `stage/hidden.rs` and `media.rs` in Devkit/gpui, the same code for Linux, Windows and LoomDesktop on the Mac. There is no step for a single system. It extends `Item::hidden_by`, which already leaves out the part of a shadow under an opaque card or photo, and replaces the search for a clear pixel one by one.

## Before and after
User instructions, callgrind, M. main is b692297d with the one line of 5985f907. The main thread per step is the mean of all 240 steps, three plays each, with the software driver not drawing. All threads is one whole run each, with the software driver (lavapipe) drawing.

| | main | after | |
|---|---|---|---|
| media-grid-zoom, main thread, per step | 13.125 | 12.841 | **-2.2 %** |
| media-grid-zoom, p99 | 39.81 | 39.74 | same |
| media-grid-zoom, all threads, whole run | 90189 | 80656 | **-10.6 %** |
| media-grid-fling, main thread, per step | 5.148 | 4.962 | **-3.6 %** |
| media-grid-fling, p99 | 9.97 | 9.82 | inside the scatter |
| media-grid-fling, all threads, whole run | 41234 | 36739 | **-10.9 %** |
| media-grid-zoom, peak memory, five plays | 329.0 MB | 326.7 MB | same |
| media-grid-fling, peak memory, five plays | 276.9 MB | 277.0 MB | same |

The other four scenes were counted on bed25979, without the third commit: at most 0.06 % above main.

Nearly all of the gain in all threads is in the threads of the software driver, which fill the pixels. On a real graphics card this work is on the card, so there the gain is only that of the main thread.

A new picture is searched once when it lies right over a box. For a page or a game that makes a new picture for every frame over a box this search costs more on the main thread than the box itself (0.83 M for 1280 x 720). No scene of the arena does that.

## Tests
- New: the box is left out without a change of the picture (ten cases) and drawn when it can be seen (nine cases), at scales of 1, 1.1, 1.25, 1.5, 1.75 and 2. The box comes back when the photo goes, moves or is replaced, with only the damaged area painted again. The box is drawn while the photo finds no place.
- Rust library tests: 929 listed, 911 passed, 0 failed, 18 ignored.
- LoomDesktop suite: 313 classes, 3866 tests, 1 failure, HeldCursorTests.testASelectionDraggedOffItsTextKeepsTheTextPointer, which fails on main too.
- Eight guards were taken out one at a time, every time at least one test fails.
- Pictures of all 240 steps, byte for byte equal to main, 240 of 240 each: media-grid-zoom, media-grid-fling, chat-fling-live, sticker-grid-fling, search-typing, chat-stream-burst, and media-grid-zoom at a scale of 1.25.

## Not run
macOS, Windows, a real graphics card, times. HostInputTests and LinuxPortalTests, which need PlatformServices.
