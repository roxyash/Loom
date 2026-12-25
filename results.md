# KEY thread, results on x86_64 (newest first)

880 of 893 Rust tests pass on check-thread-2 (0 failed, 13 ignored in the source).

Machine: Ubuntu 24.04 x86_64, 4 cores, Swift from the Docker image `swift:6.2.3-noble`, Rust 1.100.0.

## Where this session stopped

Proven (numbers below):
- frame p99 is inside the scatter of off in all five scenes with the thread, with both ways of pacing (3, 3c) and with the final code (3e). Main thread 33 to 55 % less. Process time inside the scatter.
- Pictures with check-thread-3: byte equal in all five scenes, but for the phase of the spoiler noise in 2 of 6 chat runs, which comes from the focus given by tools/hold: the control with the thread off shows the same steps (7).
- The +36 MB of the zoom were atlas pages for photos the painter kept too long; about 5 are left (3d, 3e).
- An uncovered window came back empty after the thread ended: fixed. The picture of a file drag was missing: fixed, tried on X11.

Open, in this order:
1. Stickers +11 MB (3e): give the list of a frame that is replaced in the box to the one that takes its place, and a wake with the list alone when main sends nothing (point 2 of STATE 23:55). Not begun.
2. Main is not woken when the painter ends, closing has no limit, Deferred is tried again every 16 ms, the choice of the renderer is upside down, render_to_image is empty (6). Not begun.
3. Counts are over the limit of KEY wall in chat, stickers and fling because the base e45ad74f is dearer, not because of the thread (5). Not measured on the newer zoom.
4. No graphics card, no Wayland, no Windows, no Mac was tried here.

Hashes: check-thread-0 92c876b0, check-thread-1 8cc6a644 (panic test, window that came back empty), check-thread-2 6f0a8442 (dropped pictures), check-thread-3 f1624707 (file drag, no overlap). Points 1 and 3 of STATE 23:55 are done in it, but render_to_image. No unfinished code. Next step: open point 1 on check-thread-3.

## 3e. Times of check-thread-3, 5 rounds in turns, off twice

`set3.sh`, with drawing: thread off (92c876b0), check-thread-3 on, thread off again, 92c876b0 on with tick 0. 100 runs, none failed. frame p95 and p99 of check-thread-3 are inside the scatter of off in all five scenes (p99: chat 2.93, fling 3.07, zoom 7.10, search 8.73, stickers 2.76; fling is lower than every run of off), shown median, p95 and p99 too. Main thread: chat 2.08 to 1.11 ms, fling 2.12 to 1.42, zoom 1.85 to 0.83, search 2.37 to 1.41, stickers 1.99 to 1.22.
A first set of 3 rounds (logs/times-three.txt) had the zoom p99 (9.42, off at most 9.29) and the stickers p99 (3.23, off at most 3.12) just outside; the 5 rounds with off twice do not repeat it.
Peak memory against off: zoom +5.5 (92c876b0: +34), chat +3.7, fling +3.8, search +1.8, stickers +11 (92c876b0: +3.9). So the list of dropped pictures costs the stickers and maybe the fling something. In 3d the chat was only 1 MB over off, that is not explained.


#### Set 3, with drawing, chat-fling-live

| run | main ms | process ms | frame p95 | frame p99 | wallMs | shown median | shown p95 | shown p99 | peak MB | shown lines | n |
|---|---|---|---|---|---|---|---|---|---|---|---|
| on, check-thread-3 | 1.11 [0.99 to 1.15] | 15.31 [14.47 to 15.62] | 2.06 [1.99 to 2.14] | 2.93 [2.80 to 3.07] | 4512 [4384 to 4592] | 8.45 [8.05 to 9.16] | 17.11 [16.71 to 19.15] | 23.03 [22.45 to 24.01] | 248.43 [248.30 to 248.68] | 237 [237 to 237] | 5 |
| off | 2.08 [1.97 to 2.27] | 14.70 [14.45 to 15.50] | 1.91 [1.78 to 2.17] | 2.96 [2.73 to 3.06] | 4432 [4368 to 4544] | 8.17 [7.97 to 8.83] | 16.35 [16.20 to 17.21] | 21.48 [20.97 to 22.11] | 244.75 [244.43 to 245.02] | 237 [237 to 237] | 5 |
| off again | 2.23 [1.96 to 2.27] | 15.25 [14.43 to 15.37] | 2.00 [1.94 to 2.21] | 3.06 [2.80 to 3.29] | 4464 [4432 to 4512] | 8.57 [7.81 to 8.91] | 16.84 [16.58 to 17.31] | 22.07 [21.36 to 23.04] | 244.58 [244.47 to 244.89] | 237 [237 to 237] | 5 |
| on, tick 0 | 1.08 [1.02 to 1.12] | 15.13 [14.72 to 15.37] | 2.01 [1.97 to 2.12] | 2.92 [2.89 to 3.05] | 4480 [4448 to 4592] | 8.66 [8.39 to 8.86] | 17.15 [16.61 to 18.59] | 21.86 [20.97 to 22.50] | 249.17 [248.36 to 249.77] | 237 [237 to 237] | 5 |

#### Set 3, with drawing, media-grid-fling

| run | main ms | process ms | frame p95 | frame p99 | wallMs | shown median | shown p95 | shown p99 | peak MB | shown lines | n |
|---|---|---|---|---|---|---|---|---|---|---|---|
| on, check-thread-3 | 1.42 [1.33 to 1.54] | 25.37 [24.91 to 27.29] | 2.69 [2.59 to 2.81] | 3.07 [2.95 to 3.51] | 5680 [5632 to 5936] | 7.08 [6.96 to 7.87] | 34.52 [34.05 to 37.12] | 39.37 [37.51 to 42.38] | 283.74 [283.12 to 284.16] | 240 [240 to 240] | 5 |
| off | 2.12 [2.08 to 2.27] | 25.70 [25.29 to 26.85] | 2.81 [2.70 to 2.91] | 3.41 [3.11 to 4.54] | 5856 [5792 to 5904] | 7.14 [7.04 to 7.59] | 34.62 [33.94 to 37.67] | 41.41 [40.35 to 49.67] | 279.93 [279.58 to 280.04] | 240 [240 to 240] | 5 |
| off again | 2.07 [2.02 to 2.29] | 25.01 [24.94 to 27.16] | 2.64 [2.53 to 2.85] | 3.31 [3.10 to 3.51] | 5712 [5664 to 5888] | 6.96 [6.86 to 7.82] | 34.42 [33.83 to 35.42] | 39.18 [37.86 to 43.40] | 279.75 [279.33 to 279.93] | 240 [240 to 240] | 5 |
| on, tick 0 | 1.40 [1.36 to 1.46] | 25.61 [25.01 to 26.42] | 2.70 [2.52 to 2.72] | 3.17 [2.97 to 3.39] | 5728 [5632 to 5840] | 7.13 [7.09 to 7.47] | 35.22 [33.90 to 36.07] | 39.35 [38.37 to 42.12] | 279.88 [279.63 to 280.09] | 240 [240 to 240] | 5 |

#### Set 3, with drawing, media-grid-zoom

| run | main ms | process ms | frame p95 | frame p99 | wallMs | shown median | shown p95 | shown p99 | peak MB | shown lines | n |
|---|---|---|---|---|---|---|---|---|---|---|---|
| on, check-thread-3 | 0.83 [0.81 to 0.98] | 50.65 [49.49 to 56.36] | 3.81 [3.57 to 4.91] | 7.10 [6.53 to 8.28] | 8480 [8352 to 8832] | 23.68 [22.90 to 26.02] | 35.29 [32.32 to 40.98] | 41.08 [38.14 to 47.40] | 342.61 [340.86 to 346.27] | 238 [238 to 238] | 5 |
| off | 1.85 [1.62 to 2.06] | 54.35 [49.65 to 57.75] | 4.27 [3.91 to 5.12] | 7.43 [6.93 to 9.86] | 8528 [8416 to 9088] | 25.50 [22.93 to 26.88] | 33.98 [33.44 to 39.04] | 40.85 [38.62 to 45.54] | 337.09 [334.86 to 339.34] | 238 [238 to 238] | 5 |
| off again | 1.64 [1.57 to 1.90] | 50.29 [48.93 to 55.04] | 3.51 [3.31 to 4.36] | 7.09 [6.82 to 7.56] | 8384 [8368 to 8704] | 23.84 [22.91 to 25.53] | 33.20 [31.80 to 36.36] | 40.94 [38.66 to 45.09] | 337.42 [334.60 to 338.75] | 238 [238 to 238] | 5 |
| on, tick 0 | 0.93 [0.90 to 0.97] | 53.40 [52.93 to 55.69] | 3.62 [3.19 to 4.10] | 7.79 [6.79 to 8.25] | 8816 [8560 to 9056] | 25.10 [23.51 to 26.29] | 36.20 [35.16 to 37.97] | 43.57 [40.10 to 45.72] | 371.06 [368.28 to 375.15] | 238 [238 to 238] | 5 |

#### Set 3, with drawing, search-typing

| run | main ms | process ms | frame p95 | frame p99 | wallMs | shown median | shown p95 | shown p99 | peak MB | shown lines | n |
|---|---|---|---|---|---|---|---|---|---|---|---|
| on, check-thread-3 | 1.41 [1.39 to 1.48] | 8.28 [8.07 to 8.58] | 5.35 [5.00 to 5.70] | 8.73 [8.20 to 9.11] | 4208 [4192 to 4224] | 5.34 [5.11 to 5.68] | 13.02 [12.98 to 14.01] | 16.10 [15.96 to 16.62] | 207.04 [206.79 to 207.16] | 240 [240 to 240] | 5 |
| off | 2.37 [2.31 to 2.58] | 8.29 [8.13 to 8.80] | 5.52 [5.02 to 6.05] | 9.02 [8.84 to 9.67] | 4192 [4176 to 4224] | 5.25 [5.11 to 5.69] | 12.92 [12.67 to 13.46] | 15.85 [15.32 to 16.59] | 205.27 [204.50 to 205.62] | 240 [240 to 240] | 5 |
| off again | 2.28 [2.20 to 2.45] | 8.04 [7.85 to 8.49] | 4.89 [4.71 to 5.00] | 8.54 [8.09 to 9.28] | 4192 [4160 to 4208] | 4.96 [4.78 to 5.35] | 12.41 [12.22 to 12.91] | 15.48 [15.11 to 16.07] | 204.77 [204.35 to 206.74] | 240 [240 to 240] | 5 |
| on, tick 0 | 1.40 [1.34 to 1.56] | 8.13 [7.86 to 8.71] | 5.31 [4.79 to 6.13] | 8.81 [8.13 to 10.94] | 4208 [4176 to 4256] | 5.28 [5.04 to 5.59] | 12.94 [12.25 to 13.67] | 16.03 [15.54 to 18.74] | 203.12 [203.04 to 203.57] | 240 [240 to 240] | 5 |

#### Set 3, with drawing, sticker-grid-fling

| run | main ms | process ms | frame p95 | frame p99 | wallMs | shown median | shown p95 | shown p99 | peak MB | shown lines | n |
|---|---|---|---|---|---|---|---|---|---|---|---|
| on, check-thread-3 | 1.22 [1.17 to 1.44] | 8.22 [7.93 to 9.57] | 2.31 [2.13 to 2.68] | 2.76 [2.48 to 2.92] | 4160 [4160 to 4160] | 8.42 [8.24 to 9.67] | 9.54 [9.35 to 11.48] | 10.69 [10.02 to 12.09] | 261.67 [261.33 to 262.05] | 145 [145 to 145] | 5 |
| off | 1.99 [1.88 to 2.23] | 8.58 [8.12 to 9.63] | 2.38 [2.26 to 2.72] | 2.69 [2.57 to 2.89] | 4160 [4160 to 4160] | 8.90 [8.35 to 9.84] | 9.99 [9.39 to 11.78] | 10.58 [9.58 to 12.88] | 250.62 [250.18 to 251.41] | 145 [145 to 145] | 5 |
| off again | 1.90 [1.81 to 2.25] | 8.23 [7.97 to 9.70] | 2.32 [2.19 to 2.77] | 2.56 [2.54 to 3.22] | 4160 [4160 to 4160] | 8.42 [8.21 to 9.93] | 9.45 [8.96 to 11.85] | 9.84 [9.44 to 12.76] | 250.67 [250.22 to 251.29] | 145 [145 to 145] | 5 |
| on, tick 0 | 1.26 [1.20 to 1.45] | 8.30 [8.25 to 10.18] | 2.32 [2.23 to 2.68] | 2.85 [2.56 to 2.95] | 4160 [4160 to 4160] | 8.58 [8.40 to 10.21] | 9.91 [9.13 to 12.34] | 10.94 [9.88 to 13.41] | 254.54 [253.95 to 254.86] | 145 [145 to 145] | 5 |

## 7. check-thread-3, the state to go on with

check-thread-3 = f1624707 = check-thread-2 plus two commits: the picture of a file drag is an item of the scene; main begins a frame only when the painter is idle (3c).

- Rust: 881 of 894 pass, 0 failed, 13 ignored in the source; the 17 tests of apart ten times: 10 of 10. Swift: all 3559, the same 13 failures as the base (1c), nothing else.
- Pictures against thread off of 92c876b0: with the thread off 240 of 240 equal in all five scenes. With the thread 240 of 240 in zoom, fling, search and stickers. Chat: 240 of 240 in 4 of 6 runs, 109 of 240 in 2 runs.
- What those 2 runs are: only the noise over a hidden text (spoiler) stands at another phase. Its clock runs only while the window has the focus (Painter.swift 58), and here tools/hold gives the focus by asking every 200 ms. Control: thread OFF and hold started 2.2 s later: 109 of 240 equal, the same 131 steps, the same place. So it is the test, not a wrong picture. Why it came up only with check-thread-3 (0 of 9 runs with the two older branches): not looked at, my guess is that main withholds more ticks while the first frames are painted.
- Main thread with the thread off, M per step: chat 8.229 (before 8.232), fling 6.371 (6.570): no cost. With the thread: chat 4.098 (4.130), zoom 2.650 (2.692).

### File drag
`drag.sh` of verify-system on demo/shelf.loom (row at 80,158, both files must exist), X11, pictures/drag-old_off-old_on-new_off-new_on.png (top: 92c876b0 off and on, below: check-thread-3 off and on). Old code with the thread: no picture. New code: the picture is there, the whole screen equal to thread off byte for byte while the button is held and after it; with the thread off the new code equals the old one byte for byte. One implementation for all systems, Wayland and Windows not tried. The view of gpui keeps the picture alive, the scene only looks at it, so it goes when the drag ends.

## 3d. Where the 36 MB of the zoom come from

`kinds.sh PKG SCENE ...` reads smaps every 50 ms and keeps the largest sample. MB, two runs each, 92c876b0 unless named.

| media-grid-zoom | driver textures (memfd) | malloc, all arenas | files | sum |
|---|---|---|---|---|
| off | 76.6, 76.6 | 93.4, 91.5 | 168 | 340.4, 338.7 |
| on | 111.4, 112.6 | 94.1, 95.2 | 168 | 376.2, 378.1 |
| on, check-thread-2 (one run) | 78.6 | 94.2 | 166 | 341.5 |

All of it is texture memory of the driver ("/memfd:allocation fd"): main dropped photos, the painter heard of it only after the next frame, so new photos needed atlas pages while the old ones were still full. Not a second atlas of main, not frames that wait, not malloc (massif: live heap at most 115.8 MB off, 116.6 on; MALLOC_ARENA_MAX=1 changes the sum by 2 to 7 MB on both sides). The smallest change that takes it back is the one of check-thread-2.
Chat: 30.5 to 34.5 MB of textures, 30.5 again with check-thread-2, sum 240.1 off, 240.7 and 241.2 on. Stickers: textures 29.9 to 33.2 with the thread on both branches, and with check-thread-2 malloc 32.0 to 35.4 (pixels of the stickers that wait in the list for the next frame): +7 in all. That is open.

## 3c. A second set of 5 rounds: without overlap is as good or better, so the overlap is out (check-thread-3)

`set2.sh`, 92c876b0, with drawing, order in every round: tick 0, off, on. 75 runs, none failed. Shown p99 with tick 0 against overlap: chat 23.52 to 27.79, zoom 35.79 to 38.82, fling 39.44 to 41.48, search 18.16 to 20.46, stickers 11.78 to 11.99: as good or better in all five, as in section 3. Main thread, process and frame p99 are inside each other's ranges. The one price: wallMs in the chat is 4480 against 4288 and in the search 4288 against 4160, that is the value of off, so the overlap only won time over off.
`check-thread-3` takes the overlap out: `is_busy` is "waits or is painted", LOOM_APART_TICK, the refresh interval and `took` are gone (28 lines in, 39 out). The 17 tests of apart pass, main_begins_a_frame_only_when_the_last_one_was_taken now expects exactly one frame instead of one or two.
The search and sticker rows of this set are slower than in section 3 on ALL sides (search off main 2.94 against 2.43): the machine changed, compare only inside the set.


#### Set 2, with drawing, chat-fling-live

| run | main ms | process ms | frame p95 | frame p99 | wallMs | shown median | shown p95 | shown p99 | peak MB | shown lines | n |
|---|---|---|---|---|---|---|---|---|---|---|---|
| off | 2.04 [2.01 to 2.36] | 14.81 [14.67 to 15.95] | 1.97 [1.86 to 2.29] | 3.05 [2.84 to 3.57] | 4448 [4352 to 4656] | 8.30 [8.13 to 8.93] | 16.50 [15.79 to 18.47] | 21.89 [20.77 to 24.08] | 239.89 [239.68 to 240.11] | 237 [237 to 237] | 5 |
| on | 1.02 [0.94 to 1.20] | 14.66 [13.91 to 15.98] | 1.99 [1.80 to 2.14] | 2.90 [2.62 to 3.46] | 4288 [4256 to 4368] | 8.45 [7.88 to 9.49] | 18.84 [17.96 to 20.97] | 27.79 [25.44 to 36.71] | 244.37 [244.31 to 245.70] | 237 [237 to 237] | 5 |
| on, tick 0 | 1.06 [0.99 to 1.13] | 14.85 [14.48 to 15.53] | 1.96 [1.88 to 2.08] | 2.91 [2.80 to 3.23] | 4480 [4416 to 4528] | 8.28 [7.94 to 8.98] | 17.41 [17.16 to 17.57] | 23.52 [22.32 to 24.16] | 244.27 [244.01 to 244.45] | 237 [237 to 237] | 5 |

#### Set 2, with drawing, media-grid-fling

| run | main ms | process ms | frame p95 | frame p99 | wallMs | shown median | shown p95 | shown p99 | peak MB | shown lines | n |
|---|---|---|---|---|---|---|---|---|---|---|---|
| off | 2.06 [1.88 to 2.26] | 25.40 [24.21 to 25.96] | 2.66 [2.48 to 2.74] | 3.03 [2.93 to 3.30] | 5744 [5632 to 5776] | 6.96 [6.51 to 7.54] | 35.02 [32.73 to 36.56] | 39.35 [37.67 to 40.89] | 275.36 [274.96 to 275.72] | 240 [240 to 240] | 5 |
| on | 1.34 [1.20 to 1.44] | 24.92 [23.63 to 26.04] | 2.62 [2.40 to 2.81] | 3.18 [2.96 to 3.32] | 5680 [5520 to 5824] | 6.81 [6.32 to 7.37] | 34.15 [33.08 to 38.23] | 41.48 [37.43 to 41.88] | 275.58 [275.36 to 277.57] | 240 [240 to 240] | 5 |
| on, tick 0 | 1.38 [1.27 to 1.50] | 25.41 [24.54 to 26.92] | 2.56 [2.43 to 2.77] | 3.01 [2.94 to 3.21] | 5776 [5680 to 5872] | 7.08 [6.59 to 7.82] | 35.08 [33.96 to 37.41] | 39.44 [39.00 to 43.82] | 275.53 [274.88 to 275.75] | 240 [240 to 240] | 5 |

#### Set 2, with drawing, media-grid-zoom

| run | main ms | process ms | frame p95 | frame p99 | wallMs | shown median | shown p95 | shown p99 | peak MB | shown lines | n |
|---|---|---|---|---|---|---|---|---|---|---|---|
| off | 1.52 [1.49 to 1.69] | 47.63 [46.89 to 52.34] | 3.39 [3.20 to 3.72] | 6.95 [6.35 to 8.29] | 8352 [8288 to 8672] | 22.32 [22.05 to 24.02] | 32.52 [30.70 to 36.78] | 38.69 [37.59 to 43.96] | 331.91 [330.41 to 334.45] | 238 [238 to 238] | 5 |
| on | 0.78 [0.75 to 0.79] | 48.55 [47.29 to 48.86] | 3.29 [3.19 to 3.37] | 6.57 [6.23 to 6.75] | 8320 [8224 to 8352] | 22.60 [21.73 to 23.52] | 32.07 [30.53 to 33.74] | 38.82 [37.98 to 41.41] | 368.04 [367.25 to 369.49] | 238 [238 to 238] | 5 |
| on, tick 0 | 0.76 [0.75 to 0.79] | 47.77 [47.18 to 49.64] | 3.19 [2.99 to 3.38] | 6.50 [6.39 to 6.63] | 8320 [8224 to 8384] | 22.36 [22.14 to 23.61] | 31.09 [29.40 to 32.97] | 35.79 [33.18 to 40.02] | 367.40 [365.25 to 370.12] | 238 [238 to 238] | 5 |

#### Set 2, with drawing, search-typing

| run | main ms | process ms | frame p95 | frame p99 | wallMs | shown median | shown p95 | shown p99 | peak MB | shown lines | n |
|---|---|---|---|---|---|---|---|---|---|---|---|
| off | 2.94 [2.34 to 3.10] | 9.52 [8.38 to 10.43] | 5.63 [5.03 to 7.71] | 10.20 [8.25 to 11.89] | 4288 [4176 to 4400] | 6.17 [5.28 to 7.02] | 14.30 [12.81 to 16.42] | 17.56 [15.58 to 20.58] | 200.55 [200.06 to 200.66] | 240 [240 to 240] | 5 |
| on | 1.76 [1.41 to 2.01] | 9.74 [8.20 to 11.29] | 6.16 [4.98 to 7.64] | 10.20 [8.36 to 15.39] | 4160 [4160 to 4208] | 6.52 [5.26 to 7.79] | 15.43 [13.00 to 19.81] | 20.46 [16.70 to 25.31] | 198.70 [198.23 to 199.59] | 240 [240 to 240] | 5 |
| on, tick 0 | 1.62 [1.47 to 1.99] | 9.11 [8.42 to 10.77] | 5.84 [5.13 to 6.62] | 9.87 [8.85 to 11.40] | 4288 [4240 to 4432] | 6.23 [5.49 to 7.29] | 14.99 [13.80 to 16.66] | 18.16 [17.83 to 21.84] | 198.57 [198.21 to 200.03] | 240 [240 to 240] | 5 |

#### Set 2, with drawing, sticker-grid-fling

| run | main ms | process ms | frame p95 | frame p99 | wallMs | shown median | shown p95 | shown p99 | peak MB | shown lines | n |
|---|---|---|---|---|---|---|---|---|---|---|---|
| off | 2.31 [2.10 to 2.46] | 9.72 [8.80 to 10.35] | 2.81 [2.54 to 3.09] | 3.05 [2.96 to 3.86] | 4160 [4160 to 4160] | 10.02 [9.02 to 10.67] | 11.92 [10.29 to 12.90] | 13.01 [10.67 to 14.25] | 246.84 [246.71 to 247.14] | 145 [145 to 145] | 5 |
| on | 1.37 [1.25 to 1.54] | 9.14 [8.45 to 10.00] | 2.56 [2.36 to 2.85] | 3.02 [2.57 to 3.45] | 4160 [4160 to 4160] | 9.44 [8.54 to 10.19] | 10.66 [9.61 to 11.94] | 11.99 [11.34 to 13.54] | 250.55 [250.33 to 250.75] | 145 [145 to 145] | 5 |
| on, tick 0 | 1.41 [1.36 to 1.65] | 9.27 [8.98 to 10.71] | 2.58 [2.53 to 3.10] | 2.97 [2.84 to 3.84] | 4160 [4160 to 4160] | 9.63 [9.22 to 10.94] | 10.72 [10.19 to 13.52] | 11.78 [10.88 to 14.65] | 250.30 [250.22 to 250.76] | 145 [145 to 145] | 5 |

## Answer (point 4)

| question | answer |
|---|---|
| is p99 inside the scatter of off? | YES, frame p95 and p99 in all five scenes, with BOTH ways of pacing, with drawing and without (section 3). |
| is a frame shown later? | With drawing not in chat, zoom, fling and stickers. In the search p99 is about 2 ms later (15.93 to 17.92 ms), with tick 0 0.8 ms. Without drawing the chat p99 is 2 ms later with overlap and not with tick 0. |
| is the memory of sticker-grid-fling back? | Only half: +3.4 MB instead of +7.5. NEW: media-grid-zoom needs about 36 MB more. check-thread-2 takes most of that away (+9 left) but costs the stickers +7 again. |
| which way? | The one without overlap (LOOM_APART_TICK=0) is nowhere clearly worse here and shows frames a little earlier in the chat and the search. So the rule with the display tick can go, `is_busy` becomes "waits or is painted". Not known: a real graphics card, where present may block for a whole refresh; with no overlap main then waits with it. |
| pictures | equal in all five scenes only with check-thread-2. check-thread-0 differs by one level in the zoom (234 of 240 steps) and in 2 steps of the chat. |

Still open: the memory of the stickers (3d) and the limit of the counts (5). Newest state: section 7.

## 6. The six commits, read as the strict maintainer

Tried, not only read, are the points marked (run). The systems (Wayland, Windows, Mac) are left to KEY system, as thread.md says since 17:45.

1. Closing while a frame waits: no dead lock found. Pane::drop closes the box and joins before the X window is destroyed, no lock is held during the join. (run) 4 real windows closed in the middle of zoom and chat with the thread: ended with rc 0 after 25 to 39 ms, without it 21 to 38. But the join has no limit: main waits for the painting that runs, and if present never returns (a hidden window with Fifo) closing hangs. On X11 not seen.
2. The thread ends with a panic: `Closes` closes the box, send returns false, main paints the next frame. (run, test 8812556e). BUG: an Expose without a new frame showed an empty window, fixed in 8cc6a644 (1d). Left: nobody wakes main when the thread ends, the lost frame stays lost until something asks for a new one.
3. A texture on the wrong thread: not found. Renderer, atlas and the maps in painter.rs are made and dropped on the painting thread, main only drops plain data. The field order in Canvas is right (renderer before connection). But the atlas of the painter was not told what main drops: other pictures and more memory (2b), a real gap in `media::sweep` and `stage::sweep`.
4. First frame and resize: not black for longer than without the thread. (run, live.sh, looks every 100 ms: first content after 100 to 200 ms on both sides; after ten resizes in 0.3 s the same share of black, which is the part the bench does not paint). `Link::start` blocks main until the device is open.
5. A hidden or refused surface: Deferred is tried again every 16 ms for ever, a window that stays Occluded wakes the thread 60 times a second. Needs a limit or a wake.
6. Which renderer: `open` asks for the driver name gpui_renderer_cpu. With a graphics card and no GPUI_RENDERER the thread never starts. Without a card gpui takes its own processor renderer, and then the thread would start lavapipe instead of it. Upside down for a product, fine for the experiment.
7. Main's own gpui scene is empty while the thread runs, so everything gpui itself paints on the window is lost: the picture under the pointer while a file is dragged out (`drag_out::layer`, on_drag) and `render_to_image`. Read, not tried.
8. Every window gets a device and an atlas of its own, gpui shares both between the windows. Price per second window not measured.
9. `Pane::present` leaves out the inner draw, and with it `set_input_region` after a change of the scale (X11). Loom does not call it today.
10. host.rs, backstage.rs: about 300 lines hand every method of Platform and PlatformWindow on. The test that reads gpui's source guards it, but each new gpui method is work here. A hook in gpui for "who presents this window" would replace both files; the fork stays pinned, so only a note.
11. One shared implementation: yes by form. Box, room, pacing and fallback are shared, system.rs is a trait of six small methods, linux.rs has 58 lines. Not quite clean: `open` for other systems lives as a stub in the shared file, and linux.rs means X11 only.

## 5. Counts of the main thread, 92c876b0, M instructions per step, mean of all 240

`count.sh thread:SCENE thread:SCENE:LOOM_APART=1:GPUI_RENDERER=cpu`, base = e45ad74f, send = 714606b8.

| scene | off | on | less | limit (KEY wall on) | base off | wall off |
|---|---|---|---|---|---|---|
| chat-fling-live | 8.232 | 4.130 | 4.10 | 4.05: over by 0.08 | 8.237 | 8.110 |
| sticker-grid-fling | 8.404 | 5.923 | 2.48 | 5.61: over by 0.31 | 8.405 | 8.089 |
| media-grid-fling | 6.570 | 5.107 | 1.46 | 3.62: over by 1.49 | 6.659 (send 6.677) | 4.979 |
| search-typing | 9.941 | 5.837 | 4.10 | 6.12: met | not run | 10.283 |
| media-grid-zoom | 4.725 | 2.692 | 2.03 | none | not run | 12.353 |

Three of four are over the limit, but not because of the thread: it takes away as much as in KEY wall (chat 4.06, stickers 2.48, fling 1.36, search 4.16). The zoom candidate below it is dearer: the base alone already has 6.66 in the fling against 4.98 on KEY wall's main. The difference sits in the Swift painter (`painter` 2.78 to 4.24, Window::draw the same 0.76). That is a question to the zoom candidate: it costs the fling 1.6 M per step on the main thread.

## 3b. Memory with check-thread-2, 3 rounds in turns, peak MB

`times.sh SCENE 3 drop:T drop:LOOM_APART=1:GPUI_RENDERER=cpu:T thread:LOOM_APART=1:GPUI_RENDERER=cpu:T`. Only compare inside this table, the same package was 8 to 10 MB lower than in section 3.

| scene | check-thread-2 off | check-thread-2 on | check-thread-0 on |
|---|---|---|---|
| media-grid-zoom | 326.8, 329.0, 332.9 | 337.9, 339.2, 332.0 | 361.8, 366.9, 367.0 |
| sticker-grid-fling | 246.0, 246.2, 245.7 | 253.1, 252.5, 253.1 | 249.7, 249.2, 249.2 |

So the photos that the painter keeps too long are most of the 36 MB in the zoom. Why the stickers cost more with the list was not looked at; the list keeps every dropped picture alive until the next frame is painted, that may be it.

## 2c. Pictures of the other four scenes with check-thread-2: equal

`window.sh SCENE drop drop:LOOM_APART=1:GPUI_RENDERER=cpu:LOOM_APART_WAIT=1:LOOM_APART_STATS=1`: chat, fling, search and stickers 240 of 240 steps equal, byte for byte, each. Together with 2b all five scenes.

## 2b. The cause of the zoom pictures, and a fix: check-thread-2 = 240 of 240 equal

`check-thread-2` = check-thread-1 plus one commit: every photo that main drops goes along with the next frame, the painter calls `cx.drop_image` for it BEFORE it paints, as main does without the thread. `window.sh media-grid-zoom thread drop:LOOM_APART=1:GPUI_RENDERER=cpu:LOOM_APART_WAIT=1:LOOM_APART_STATS=1 drop`: on against off 240 of 240 steps equal, 307 of 307 jobs presented. So the one level came from the place in the shared atlas, as read. 17 of 17 tests of apart pass. Open in this throwaway commit: a frame that is replaced in the box takes its list with it (gpui then lets go by the weak pointer as before), and the list keeps the photos alive as long as main sends no frame.

## 3. Times and memory, 92c876b0

`alltimes.sh` = `times.sh SCENE 5 thread:T thread:LOOM_APART=1:GPUI_RENDERER=cpu:T thread:LOOM_APART=1:GPUI_RENDERER=cpu:LOOM_APART_TICK=0:T thread+:T`, T = LOOM_APART_TIMES=1. In turns, program on cores 2 and 3, X server and all else on 0 and 1, nothing else running (one git push during the first chat rounds). 200 runs, none failed. Median of 5 rounds [smallest to largest]. main ms = sum of stages.cpuMs / frames, process ms = processMs / frames, frame = frameMs, wallMs = the 240 steps, shown = from the tick to the shown frame. Raw: times.tar.xz.
"Inside the scatter" below means: the median lies between the smallest and the largest of the 10 runs of off and off again.

What they say:
- frame p95 and p99: inside the scatter in all five scenes, with drawing and without, with BOTH ways of pacing. Zoom p99 7.01 and 6.74 off, 7.29 on, 6.86 with tick 0 (KEY wall had 8.44 to 18.46). Fling 2.99 and 3.09 off, 3.05 on, 3.07 with tick 0 (wall: 2.88 to 9.04). KEY wall's own commit was not run again here, this machine is faster than that one (chat process ms 16.0 against 21.1).
- wallMs: never above the scatter, so the withheld ticks do not stretch the scenes.
- main thread: chat 2.33 to 1.06 ms, zoom 1.62 to 0.86, fling 1.91 to 1.33, search 2.43 to 1.52, stickers 1.84 to 1.20. Process: inside the scatter.
- shown with drawing: inside the scatter in chat, zoom, fling and stickers. Search is a little later: p99 15.93 to 17.92 ms, with tick 0 16.74 (off at most 16.46); p95 13.83, 13.59 with tick 0 (off at most 13.60).
- shown without drawing: chat p99 10.77 to 12.85 ms outside (tick 0: 9.89, inside); fling p99 8.31 inside, tick 0 8.79 just outside (off at most 8.54); zoom median 2.22 to 2.59 ms (2.86 with tick 0) outside, its p95 and p99 inside.
- shown starts at the tick. A tick that main withholds because the box is full starts later, that wait is not in it, only in wallMs.
- peak memory: ZOOM +36 MB (339.86 and 341.67 to 377.19, no overlap, the same with tick 0 and without drawing: +41). Chat +4.3, stickers +3.4 (+3.9 without drawing, no overlap there), fling equal, search 1.8 less.
- Hint only, other machine: main thread mean against GTK in verify-gtk cb1f2903: zoom 0.86 (GTK 0.99), fling 1.33 (1.36), search 1.52 (2.38).

#### with drawing, chat-fling-live

| run | main ms | process ms | frame p95 | frame p99 | wallMs | shown median | shown p95 | shown p99 | peak MB | shown lines | n |
|---|---|---|---|---|---|---|---|---|---|---|---|
| off | 2.33 [2.04 to 2.42] | 16.01 [14.66 to 16.07] | 2.18 [1.94 to 2.31] | 3.01 [2.85 to 3.45] | 4624 [4400 to 4704] | 9.02 [8.45 to 9.45] | 17.94 [16.10 to 21.50] | 23.14 [20.47 to 33.63] | 248.00 [247.31 to 256.39] | 237 [237 to 237] | 5 |
| off again | 2.00 [1.97 to 2.26] | 14.63 [14.37 to 15.50] | 2.00 [1.84 to 2.09] | 3.04 [2.94 to 3.19] | 4448 [4368 to 4496] | 8.17 [7.71 to 9.05] | 16.94 [15.96 to 17.19] | 21.60 [20.46 to 22.90] | 247.83 [247.33 to 248.28] | 237 [237 to 237] | 5 |
| on | 1.06 [0.95 to 1.10] | 15.06 [14.23 to 15.36] | 1.83 [1.81 to 2.09] | 3.00 [2.85 to 3.12] | 4288 [4272 to 4368] | 8.53 [7.97 to 8.75] | 19.20 [18.21 to 20.48] | 27.22 [23.67 to 27.60] | 252.32 [251.95 to 253.43] | 237 [237 to 237] | 5 |
| on, tick 0 | 1.04 [0.92 to 1.23] | 14.75 [14.02 to 16.25] | 1.91 [1.75 to 2.27] | 2.96 [2.74 to 3.22] | 4400 [4368 to 4640] | 8.44 [7.66 to 9.53] | 16.38 [16.13 to 18.45] | 23.34 [21.45 to 24.43] | 252.24 [251.78 to 252.35] | 237 [237 to 237] | 5 |

#### with drawing, media-grid-fling

| run | main ms | process ms | frame p95 | frame p99 | wallMs | shown median | shown p95 | shown p99 | peak MB | shown lines | n |
|---|---|---|---|---|---|---|---|---|---|---|---|
| off | 1.91 [1.78 to 2.15] | 24.87 [23.71 to 26.24] | 2.45 [2.38 to 2.71] | 2.99 [2.82 to 3.21] | 5664 [5664 to 5856] | 6.70 [6.32 to 7.28] | 33.63 [33.50 to 35.98] | 40.49 [39.18 to 42.46] | 283.79 [283.15 to 291.05] | 240 [240 to 240] | 5 |
| off again | 2.09 [1.77 to 2.26] | 25.68 [23.69 to 26.99] | 2.70 [2.22 to 2.71] | 3.09 [2.95 to 3.30] | 5824 [5584 to 5904] | 7.18 [6.39 to 7.77] | 34.81 [33.75 to 38.75] | 40.85 [39.80 to 42.94] | 283.33 [280.86 to 283.57] | 240 [240 to 240] | 5 |
| on | 1.33 [1.29 to 1.35] | 24.94 [24.73 to 25.62] | 2.51 [2.43 to 2.70] | 3.05 [3.01 to 3.25] | 5632 [5584 to 5824] | 6.86 [6.66 to 7.12] | 35.25 [33.67 to 37.27] | 41.83 [40.27 to 42.52] | 283.50 [283.41 to 285.54] | 240 [240 to 240] | 5 |
| on, tick 0 | 1.36 [1.22 to 1.51] | 25.33 [24.05 to 27.13] | 2.68 [2.49 to 2.77] | 3.07 [2.82 to 3.21] | 5728 [5632 to 5904] | 6.93 [6.50 to 7.70] | 34.95 [33.62 to 36.52] | 39.24 [37.97 to 43.26] | 283.57 [281.21 to 284.17] | 240 [240 to 240] | 5 |

#### with drawing, media-grid-zoom

| run | main ms | process ms | frame p95 | frame p99 | wallMs | shown median | shown p95 | shown p99 | peak MB | shown lines | n |
|---|---|---|---|---|---|---|---|---|---|---|---|
| off | 1.62 [1.52 to 1.81] | 49.96 [47.91 to 52.81] | 3.59 [3.22 to 3.84] | 7.01 [6.86 to 7.76] | 8464 [8288 to 8624] | 22.96 [22.36 to 24.61] | 34.22 [30.23 to 35.94] | 39.55 [38.08 to 45.92] | 339.86 [337.27 to 345.97] | 238 [238 to 238] | 5 |
| off again | 1.60 [1.57 to 1.71] | 48.98 [48.68 to 50.98] | 3.58 [3.29 to 3.88] | 6.74 [6.57 to 7.43] | 8400 [8304 to 8448] | 22.73 [22.21 to 24.06] | 33.77 [31.16 to 35.28] | 40.15 [38.94 to 41.27] | 341.67 [339.76 to 342.30] | 238 [238 to 238] | 5 |
| on | 0.86 [0.77 to 0.91] | 51.16 [48.18 to 53.98] | 3.47 [3.43 to 3.90] | 7.29 [6.95 to 7.37] | 8432 [8336 to 8752] | 23.69 [22.55 to 25.57] | 34.42 [32.57 to 37.19] | 40.79 [38.37 to 42.25] | 377.19 [374.63 to 380.36] | 238 [238 to 238] | 5 |
| on, tick 0 | 0.81 [0.79 to 0.82] | 49.69 [48.59 to 50.31] | 3.37 [3.15 to 3.62] | 6.86 [6.58 to 7.09] | 8400 [8336 to 8416] | 22.87 [22.58 to 23.39] | 32.76 [31.80 to 33.91] | 38.13 [35.69 to 39.32] | 377.23 [374.70 to 380.72] | 238 [238 to 238] | 5 |

#### with drawing, search-typing

| run | main ms | process ms | frame p95 | frame p99 | wallMs | shown median | shown p95 | shown p99 | peak MB | shown lines | n |
|---|---|---|---|---|---|---|---|---|---|---|---|
| off | 2.43 [2.30 to 2.60] | 8.51 [8.39 to 8.84] | 5.19 [4.92 to 6.04] | 8.90 [8.30 to 9.05] | 4208 [4176 to 4256] | 5.24 [4.93 to 5.81] | 12.82 [12.53 to 13.21] | 15.93 [15.46 to 16.46] | 208.71 [208.44 to 215.11] | 240 [240 to 240] | 5 |
| off again | 2.47 [2.31 to 2.66] | 8.52 [8.17 to 8.89] | 5.19 [4.77 to 6.91] | 9.21 [8.74 to 9.56] | 4192 [4176 to 4224] | 5.24 [5.17 to 5.63] | 13.26 [12.54 to 13.60] | 15.87 [15.46 to 16.40] | 208.65 [208.50 to 208.89] | 240 [240 to 240] | 5 |
| on | 1.52 [1.41 to 1.57] | 8.64 [8.15 to 8.94] | 5.58 [5.28 to 5.96] | 8.93 [8.12 to 9.42] | 4160 [4160 to 4160] | 5.56 [5.30 to 5.89] | 13.83 [13.09 to 14.93] | 17.92 [15.81 to 18.66] | 206.96 [206.60 to 207.09] | 240 [240 to 240] | 5 |
| on, tick 0 | 1.50 [1.41 to 1.53] | 8.49 [8.22 to 8.55] | 5.24 [5.03 to 6.03] | 8.97 [8.52 to 9.18] | 4224 [4208 to 4256] | 5.57 [5.34 to 5.76] | 13.59 [12.89 to 14.11] | 16.74 [16.25 to 17.56] | 206.73 [206.54 to 207.22] | 240 [240 to 240] | 5 |

#### with drawing, sticker-grid-fling

| run | main ms | process ms | frame p95 | frame p99 | wallMs | shown median | shown p95 | shown p99 | peak MB | shown lines | n |
|---|---|---|---|---|---|---|---|---|---|---|---|
| off | 1.84 [1.63 to 2.01] | 8.17 [7.54 to 8.77] | 2.33 [2.05 to 2.39] | 2.52 [2.43 to 2.70] | 4160 [4160 to 4160] | 8.33 [7.57 to 8.93] | 9.46 [8.43 to 10.12] | 10.03 [8.53 to 11.07] | 254.38 [254.02 to 258.28] | 145 [145 to 145] | 5 |
| off again | 1.90 [1.63 to 1.95] | 8.29 [7.60 to 8.43] | 2.27 [2.13 to 2.38] | 2.62 [2.47 to 2.71] | 4160 [4160 to 4160] | 8.47 [7.55 to 8.66] | 9.50 [8.55 to 9.66] | 9.88 [9.35 to 9.99] | 254.05 [252.31 to 254.40] | 145 [145 to 145] | 5 |
| on | 1.20 [1.13 to 1.30] | 8.20 [7.98 to 8.92] | 2.30 [2.15 to 2.34] | 2.59 [2.55 to 2.72] | 4160 [4160 to 4160] | 8.37 [8.00 to 9.01] | 9.27 [9.04 to 10.37] | 10.31 [9.88 to 11.17] | 257.75 [255.99 to 258.39] | 145 [145 to 145] | 5 |
| on, tick 0 | 1.21 [1.12 to 1.33] | 8.40 [7.68 to 8.92] | 2.26 [2.07 to 2.49] | 2.65 [2.36 to 3.23] | 4160 [4160 to 4160] | 8.52 [7.82 to 9.10] | 9.38 [8.72 to 10.05] | 10.54 [9.68 to 11.34] | 257.91 [257.66 to 258.63] | 145 [145 to 145] | 5 |

#### LP_NO_RAST=1, chat-fling-live

| run | main ms | process ms | frame p95 | frame p99 | wallMs | shown median | shown p95 | shown p99 | peak MB | shown lines | n |
|---|---|---|---|---|---|---|---|---|---|---|---|
| off | 1.91 [1.83 to 2.15] | 5.14 [4.93 to 5.81] | 1.80 [1.73 to 2.08] | 2.64 [2.41 to 2.73] | 4176 [4176 to 4176] | 3.58 [3.38 to 4.03] | 5.76 [5.16 to 6.32] | 10.77 [10.02 to 11.75] | 243.83 [243.55 to 244.17] | 237 [237 to 237] | 5 |
| off again | 1.96 [1.88 to 2.03] | 5.20 [5.13 to 5.46] | 1.86 [1.79 to 1.89] | 2.60 [2.47 to 2.86] | 4176 [4176 to 4176] | 3.74 [3.60 to 3.77] | 5.42 [5.23 to 6.38] | 10.18 [9.81 to 10.91] | 243.47 [243.43 to 244.00] | 237 [237 to 237] | 5 |
| on | 0.97 [0.88 to 1.00] | 5.21 [4.87 to 5.33] | 1.76 [1.69 to 1.87] | 2.60 [2.39 to 2.73] | 4160 [4160 to 4176] | 3.77 [3.43 to 3.86] | 5.86 [5.71 to 6.39] | 12.85 [12.09 to 14.27] | 248.68 [247.93 to 250.15] | 237 [237 to 237] | 5 |
| on, tick 0 | 0.96 [0.88 to 1.07] | 5.27 [4.76 to 5.69] | 1.80 [1.63 to 2.04] | 2.69 [2.37 to 2.81] | 4176 [4176 to 4176] | 3.68 [3.42 to 4.11] | 5.98 [5.49 to 6.15] | 9.89 [9.43 to 10.32] | 248.24 [248.06 to 248.69] | 237 [237 to 237] | 5 |

#### LP_NO_RAST=1, media-grid-fling

| run | main ms | process ms | frame p95 | frame p99 | wallMs | shown median | shown p95 | shown p99 | peak MB | shown lines | n |
|---|---|---|---|---|---|---|---|---|---|---|---|
| off | 1.94 [1.86 to 2.03] | 8.89 [8.82 to 9.12] | 2.31 [2.23 to 2.79] | 2.76 [2.73 to 3.77] | 4160 [4160 to 4160] | 3.89 [3.80 to 4.09] | 5.22 [4.85 to 6.76] | 7.92 [6.94 to 8.54] | 277.76 [277.20 to 278.90] | 240 [240 to 240] | 5 |
| off again | 1.89 [1.87 to 2.06] | 8.83 [8.71 to 9.23] | 2.30 [2.24 to 2.38] | 2.64 [2.58 to 3.14] | 4160 [4160 to 4160] | 3.80 [3.79 to 4.09] | 4.94 [4.90 to 5.42] | 7.15 [5.75 to 8.40] | 278.25 [277.29 to 278.49] | 240 [240 to 240] | 5 |
| on | 1.29 [1.22 to 1.31] | 8.97 [8.76 to 9.10] | 2.32 [2.23 to 2.34] | 2.69 [2.61 to 2.73] | 4160 [4160 to 4160] | 4.01 [3.82 to 4.07] | 5.30 [5.15 to 5.31] | 8.31 [7.14 to 10.13] | 277.76 [277.27 to 278.19] | 240 [240 to 240] | 5 |
| on, tick 0 | 1.29 [1.21 to 1.45] | 8.92 [8.68 to 9.49] | 2.33 [2.19 to 2.54] | 2.74 [2.60 to 2.80] | 4160 [4160 to 4160] | 3.98 [3.85 to 4.39] | 5.44 [4.94 to 5.92] | 8.79 [8.59 to 11.36] | 277.18 [277.04 to 277.48] | 240 [240 to 240] | 5 |

#### LP_NO_RAST=1, media-grid-zoom

| run | main ms | process ms | frame p95 | frame p99 | wallMs | shown median | shown p95 | shown p99 | peak MB | shown lines | n |
|---|---|---|---|---|---|---|---|---|---|---|---|
| off | 1.28 [1.23 to 1.37] | 8.45 [8.22 to 8.62] | 3.14 [3.08 to 3.50] | 6.50 [6.36 to 6.93] | 4192 [4176 to 4224] | 2.22 [2.16 to 2.42] | 6.58 [5.74 to 8.62] | 14.91 [13.99 to 16.69] | 326.41 [325.45 to 329.57] | 238 [238 to 238] | 5 |
| off again | 1.26 [1.20 to 1.34] | 8.32 [7.94 to 8.65] | 3.15 [2.95 to 3.23] | 6.83 [6.43 to 6.96] | 4208 [4176 to 4208] | 2.33 [2.11 to 2.38] | 7.07 [5.33 to 7.93] | 15.91 [13.88 to 16.14] | 326.70 [326.00 to 330.15] | 238 [238 to 238] | 5 |
| on | 0.67 [0.64 to 0.70] | 8.51 [8.12 to 8.81] | 3.14 [3.01 to 3.18] | 6.63 [6.25 to 7.22] | 4160 [4160 to 4160] | 2.59 [2.52 to 2.87] | 8.10 [7.94 to 8.23] | 13.15 [11.95 to 13.97] | 367.40 [361.80 to 368.48] | 238 [238 to 238] | 5 |
| on, tick 0 | 0.69 [0.62 to 0.70] | 8.61 [8.22 to 8.72] | 3.02 [2.90 to 3.26] | 6.51 [6.25 to 6.84] | 4208 [4160 to 4208] | 2.86 [2.51 to 2.98] | 8.33 [7.93 to 8.99] | 15.91 [11.97 to 15.99] | 367.76 [362.75 to 373.56] | 238 [238 to 238] | 5 |

#### LP_NO_RAST=1, search-typing

| run | main ms | process ms | frame p95 | frame p99 | wallMs | shown median | shown p95 | shown p99 | peak MB | shown lines | n |
|---|---|---|---|---|---|---|---|---|---|---|---|
| off | 2.60 [2.52 to 2.68] | 5.57 [5.38 to 5.68] | 5.32 [5.02 to 6.29] | 9.02 [8.61 to 9.97] | 4160 [4160 to 4160] | 3.89 [3.69 to 3.92] | 10.21 [9.88 to 10.43] | 13.51 [12.37 to 14.01] | 205.62 [205.55 to 205.96] | 240 [240 to 240] | 5 |
| off again | 2.62 [2.45 to 2.79] | 5.55 [5.27 to 5.85] | 5.20 [5.01 to 5.94] | 8.91 [8.20 to 9.35] | 4160 [4160 to 4160] | 3.94 [3.61 to 4.13] | 10.12 [9.84 to 11.02] | 12.81 [12.33 to 14.22] | 205.74 [205.44 to 206.14] | 240 [240 to 240] | 5 |
| on | 1.52 [1.46 to 1.63] | 5.51 [5.22 to 5.75] | 5.76 [5.17 to 6.04] | 8.90 [8.45 to 9.53] | 4160 [4160 to 4160] | 3.87 [3.56 to 4.06] | 10.30 [9.98 to 10.52] | 12.95 [12.17 to 13.37] | 204.16 [203.75 to 204.57] | 240 [240 to 240] | 5 |
| on, tick 0 | 1.53 [1.47 to 1.58] | 5.48 [5.35 to 5.64] | 5.41 [5.12 to 5.71] | 8.91 [8.54 to 9.88] | 4160 [4160 to 4176] | 3.86 [3.65 to 3.97] | 10.00 [9.69 to 10.08] | 13.35 [12.50 to 14.19] | 204.06 [203.48 to 204.27] | 240 [240 to 240] | 5 |

#### LP_NO_RAST=1, sticker-grid-fling

| run | main ms | process ms | frame p95 | frame p99 | wallMs | shown median | shown p95 | shown p99 | peak MB | shown lines | n |
|---|---|---|---|---|---|---|---|---|---|---|---|
| off | 1.95 [1.83 to 2.06] | 3.29 [3.12 to 3.46] | 2.40 [2.13 to 2.45] | 2.65 [2.49 to 2.94] | 4160 [4160 to 4160] | 4.48 [4.28 to 4.70] | 5.31 [4.98 to 5.62] | 5.88 [5.42 to 5.97] | 252.42 [252.23 to 252.73] | 145 [145 to 145] | 5 |
| off again | 1.93 [1.70 to 2.14] | 3.27 [2.99 to 3.54] | 2.32 [2.13 to 2.76] | 2.65 [2.40 to 3.32] | 4160 [4160 to 4160] | 4.34 [3.99 to 4.82] | 5.24 [4.79 to 5.95] | 5.85 [5.40 to 7.33] | 253.00 [252.21 to 253.09] | 145 [145 to 145] | 5 |
| on | 1.25 [1.20 to 1.32] | 3.36 [3.18 to 3.48] | 2.25 [2.19 to 2.37] | 2.58 [2.50 to 2.68] | 4160 [4160 to 4160] | 4.57 [4.36 to 4.84] | 5.48 [5.12 to 5.64] | 6.32 [5.87 to 6.54] | 256.34 [255.80 to 256.44] | 145 [145 to 145] | 5 |
| on, tick 0 | 1.25 [1.20 to 1.27] | 3.35 [3.22 to 3.36] | 2.26 [2.14 to 2.35] | 2.59 [2.56 to 2.73] | 4160 [4160 to 4160] | 4.64 [4.49 to 4.69] | 5.50 [5.15 to 5.56] | 6.10 [5.90 to 6.35] | 256.20 [253.64 to 256.45] | 145 [145 to 145] | 5 |

## 2. Pictures: equal in three scenes, one level off in the zoom and in two steps of the chat

`window.sh SCENE thread thread+ thread:LOOM_APART=1:GPUI_RENDERER=cpu:LOOM_APART_WAIT=1:LOOM_APART_STATS=1`, 92c876b0, read from the X server, 240 steps, byte for byte.

| scene | off against off | on against off | jobs = presented |
|---|---|---|---|
| media-grid-zoom | 240 equal | 6 equal; 233 steps differ by one level, step 75 by two; 3245 pixels in the worst step (108) | 305 |
| media-grid-fling | 240 equal | 240 equal | 316 |
| search-typing | 240 equal | 240 equal | see log |
| chat-fling-live | 240 equal | 238 equal; step 121: 1 pixel, step 122: 9 pixels, one level | see log |
| sticker-grid-fling | 240 equal | 240 equal | see log |

KEY wall had 240 of 240 in all five. The cause is not proven yet. What I read: main tells only its own atlas that a photo is gone (`cx.drop_image` in media::sweep, BEFORE the frame is painted), the painter's gpui notices it by the weak pointer AFTER its next frame. A new photo then gets another place in the shared atlas and may be sampled one level apart. A test of this is on the way (`check-thread-2`).

## 1d. Finding: an uncovered window comes back empty after the painter ended (fixed on check-thread-1)

While the thread paints, main's own gpui scene holds nothing but the pointer style (`apart::paint` calls `scene.point`). When the thread ends (panic, error), the next new frame is painted by main again, but an Expose WITHOUT a new frame made `Pane::present` draw main's empty scene. Test `an_uncovered_window_shows_its_last_frame_after_the_painter_ended`: 0 red pixels for 480000 on 92c876b0's code. Fix 8cc6a644: `Pane::whole` asks gpui for a complete render (`force_render`) as long as a closed link is in LINKS, the paint that follows takes the link out. 17 of 17 tests of apart pass with it.
A second new test (8812556e) with a painter that panics: `wait` returns at once, `send` returns false, closing does not hang. It passed without a fix.

`check-thread-1` = 8cc6a644 = check-thread-0 plus these two commits. Everything measured below or above without another word is 92c876b0.

## 1c. Swift tests, LoomDesktop package

Debug build, all 3559 tests in 3 processes (`suite.sh`), host library of 92c876b0 (release, --features capture, with the mark). 13 failures in 2 tests, both in SceneCarryTests (testABarThatFadesDuringAZoomLooksLikeAPaintedOne, testAWheelDuringAZoomMovesTheKeptScene), only by the number of moved steps, no picture differs. They fail alone too. The base e45ad74f has the same 13 failures with the same numbers (compared line by line with logs/scenecarry-e45ad74f.txt of verify-whole). So the six commits bring no new failure. These tests have no X window, the thread does not run in them.

## 1b. Rust library tests

- `cargo test --lib --features capture`, debug, all 891 listed tests over 4 processes (`shards.sh`): 878 passed, 0 failed, 13 ignored (marked so in the source).
- The 15 tests of apart (8 in apart/tests.rs, 6 in slot.rs, 1 in host.rs): `testbin desktop::apart`, 10 of 10 runs on the quiet machine pass (0.25 s each). 40 more runs, 12 at a time on 4 cores: 40 of 40 pass. No test that fails now and then was found.
- No fix was needed, so `check-thread-1` has no commit from this step.

## 1a. The Rust library compiles

92c876b0 (`check-thread-0`) compiles as it is, no fix needed: `cargo test --locked --lib --features capture --no-run` in Devkit/gpui. The lock file is right as well (--locked). Warnings: logs/warnings.txt.
