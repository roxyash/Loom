# LoomDesktop: the walk over all pictures after a frame only counts a picture that is put away

Branch `check-ready-sweep`, one commit (20c56e73) on 5985f907.

## What and why
After every frame LoomDesktop goes over all pictures the window ever opened, to give back what is no longer used. For each it emptied sets, looked for things to retire and asked whether to read the file, also for a picture that has rested for a long time and has nothing left.

## How it works
- A picture that is not shown, has no prepared copy, no soft copy, no texture and no open question about its file is "put away". The walk only raises the number of frames it has rested and goes on.
- A row that is replayed keeps its pictures. It marked each of them by writing all its prepared sizes into a set in every frame. Now one flag says "all of them", and the walk leaves the sizes alone.
- What is given back, and when, stays the same. The walk still visits every picture.

Shared part: `media.rs` in Devkit/gpui, the same code for Linux, Windows and LoomDesktop on the Mac. There is no step for a single system. It extends the walk (`retire_idle`) and replaces the set that `loom_image_keep` filled.

It touches the same lines as the third commit of `check-ready-boxes`, which skips part of the same work in another way. The two were not put together: whichever comes second needs a small change.

## Before and after
User instructions of the main thread, M per step, mean of all 240 steps, callgrind. main is b692297d with the one line of 5985f907.

| scene | plays | main | after | |
|---|---|---|---|---|
| media-grid-zoom | 3 and 2 | 13.125 | 13.079 | -0.35 % |
| media-grid-fling | 6 and 3 | 5.151 | 5.093 | **-1.1 %** |
| chat-fling-live | 2 and 1 | 8.109 | 8.104 | -0.06 % |
| sticker-grid-fling | 2 and 1 | 8.223 | 8.213 | -0.12 % |

search-typing and chat-stream-burst were not counted. How it grows with the number of opened pictures was not measured.

## Tests
- New: a kept picture keeps all its sizes for one walk; only a picture with nothing left is put away, also not one with a texture or a soft copy.
- Rust library tests: 928 listed, 910 passed, 0 failed, 18 ignored.
- Pictures of all 240 steps of media-grid-zoom and media-grid-fling, byte for byte equal to main: 240 of 240 each.

## Not run
macOS, Windows, a real graphics card, times, the LoomDesktop suite on this commit, a window with thousands of opened pictures.
