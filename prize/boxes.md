# KEY boxes: a box right under an opaque photo is not drawn

Branch `check-boxes-0` = f0481c48, three commits on main bed25979, only Rust in Devkit/gpui (media.rs, stage/hidden.rs). Never compiled. If it holds it becomes a pull request of its own, so it has to be true to the last detail. Fixes go to `check-boxes-1` and following.
c19339f8 the question whether a picture is opaque looks at whole blocks of its pixels. a03b77df a box is left out when the next item is a photo without radius, with opacity 1, without a clear pixel, with the same clip, whose device pixels cover all of the box's. f0481c48 a photo is searched for clear pixels only when it is shown a second time.
In media-grid-zoom about 81 boxes per step lie under photos. Expected by calculation, not measured: 0.25 M instructions of the main thread less per step and a third fewer filled pixels.

1. Compile, `cargo test --lib --features capture` in Devkit/gpui, then the complete LoomDesktop suite. A failure: alone twice, then on main bed25979.
2. Packages of main bed25979, of a03b77df and of f0481c48.
3. Pictures, all 240 steps, main, main again, f0481c48: media-grid-zoom, media-grid-fling, chat-fling-live, sticker-grid-fling, search-typing, chat-stream-burst. The shared atlas may shift photos by one level at an edge, so compare main with main first. Then the same with the processor renderer (`GPUI_RENDERER=cpu`) for the two media scenes: the rounding rule is claimed for every renderer.
4. Counts of the main thread, main twice, a03b77df, f0481c48: the same six scenes. Mean of all 240 steps, p99, max. Does f0481c48 bring anything over a03b77df? If it brings less than 0.3 % anywhere, say that it can go.
5. All threads together (callgrind without LP_NO_RAST, or perf stat instructions if the machine allows it) for the two media scenes: what do the fewer filled pixels bring?
6. Correctness by reading and by test: a photo that disappears or is replaced in the frame after, a photo that has no place in the atlas yet, damage (is the area of a box that goes away or comes back repainted?), a picture from a web page or a game that changes every frame, fractional scales 1.25 and 1.5. A test for each case that has none. A test must fail when its guard is removed: do the mutations.
7. Then the commit 16080139 of branch `check-calm-0` (media.rs only, less work for photos at rest in the sweep) cherry-picked on top: compile, tests, count of the two media scenes with and without it.
8. Write down for the text of a pull request: one sentence per commit, the table before and after, tests that ran, what was not checked (macOS, Windows, a real graphics card, wall time).
