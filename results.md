# KEY wall, results on x86_64 (newest first)

Runs are named: off = `wall:SCENE`, on = `wall:SCENE:LOOM_FLIGHT=7:GPUI_RENDERER=cpu`. All of commit 1170c5e7.

## Verdict: main thread passes, memory does not
| condition | result |
|---|---|
| main thread at least 1.0 M less in the chat | passed: 8.110 to 4.050 M, 3.56 M less without the step that makes a pipeline |
| pictures equal | passed: 240 of 240 in all five scenes, byte for byte, read from the X server |
| every presented frame there | passed: jobs sent = jobs presented in every run |
| whole process not worse than the scatter | CPU time: inside the scatter in all five scenes. Instructions: chat +0.157 M and media fling +0.128 M per step, outside the scatter of two runs (0.053 and 0.071), 0.8 % at most |
| memory not worse than the scatter | not passed: sticker-grid-fling +7.5 MB with no overlap of the rounds. Medians are higher in the other four scenes too, by 2 to 4 MB, most of their ranges touch or overlap |

It is not a fail by the rule of the task either (under 0.5 M less, or pictures that differ). Open besides memory: a frame can be shown later, see 5. The cause of the memory was not looked for.

## 5. Times and memory
`times.sh SCENE 5 wall:LOOM_FLIGHT=8:LOOM_APART_TIMES=1 wall:LOOM_FLIGHT=7:GPUI_RENDERER=cpu:LOOM_APART_TIMES=1 wall+:LOOM_FLIGHT=8:LOOM_APART_TIMES=1`, in turns, program pinned to cores 2 and 3, X server on 0 and 1, nothing else running. Table by times-table.py: median of 5 rounds [smallest to largest]. process ms = processMs / frames, main ms = sum of stages.cpuMs / frames, frame = frameMs with the percentile of tools/arena, shown = time from the tick to the shown frame, steps 0 to 239, only steps that present. Reports and logs: times.tar.xz.

What they say:
- Main-thread CPU per frame: chat 2.76 to 1.38 ms, zoom 4.00 to 3.22, stickers 2.24 to 1.41, media fling 2.31 to 1.42, search 3.91 to 2.19. Far outside the scatter everywhere.
- CPU of the whole process: inside the scatter everywhere.
- With drawing by the software driver on two cores, frame p95 and p99 are worse with the thread in the chat (p95 2.41 to 3.55 ms), zoom (4.62 to 11.87) and media fling (2.41 to 6.55), and a frame is shown later (chat p95 24 to 60 ms, zoom 44 to 112, media fling 46 to 119). Stickers and search show no such change in frame p95 and p99.
- With LP_NO_RAST=1, so with no drawing, frame p95 and p99 are inside the scatter in all five scenes. So the worse frame times come with the drawing of the software driver. That the drawing threads take the two cores from the main thread is my reading, not measured. What remains is shown p99: chat 9.45 to 12.32 ms, outside the scatter; media fling 7.80 to 9.18, inside the range of off; zoom, search and stickers inside it.
- No graphics card was in this machine, so what a user would see on one is not known.

### with drawing, chat-fling-live

| run | process ms | main ms | frame p95 | frame p99 | shown median | shown p95 | shown p99 | peak MB | n |
|---|---|---|---|---|---|---|---|---|---|
| off | 21.14 [20.62 to 21.62] | 2.76 [2.64 to 2.85] | 2.41 [2.28 to 2.58] | 3.15 [3.01 to 3.19] | 12.09 [11.87 to 12.60] | 24.36 [23.22 to 25.19] | 27.86 [27.49 to 30.16] | 247.78 [246.14 to 248.34] | 5 |
| on | 21.28 [21.00 to 23.79] | 1.38 [1.36 to 1.61] | 3.55 [2.74 to 5.59] | 7.66 [6.51 to 9.13] | 12.60 [12.27 to 16.24] | 60.08 [59.62 to 77.40] | 86.28 [76.32 to 103.72] | 251.27 [249.34 to 253.76] | 5 |
| off again | 21.40 [20.79 to 21.85] | 2.83 [2.74 to 2.85] | 2.46 [2.35 to 2.52] | 3.27 [3.18 to 3.34] | 12.19 [11.79 to 12.38] | 23.83 [23.62 to 25.42] | 28.82 [26.98 to 32.88] | 248.29 [246.05 to 249.98] | 5 |

### with drawing, media-grid-fling

| run | process ms | main ms | frame p95 | frame p99 | shown median | shown p95 | shown p99 | peak MB | n |
|---|---|---|---|---|---|---|---|---|---|
| off | 32.68 [32.48 to 35.04] | 2.31 [2.28 to 2.53] | 2.41 [2.36 to 2.90] | 2.88 [2.67 to 3.74] | 8.80 [8.56 to 9.35] | 45.99 [44.48 to 49.73] | 51.17 [48.72 to 53.21] | 281.96 [281.30 to 289.02] | 5 |
| on | 32.20 [32.13 to 37.13] | 1.42 [1.39 to 1.75] | 6.55 [3.88 to 8.64] | 9.04 [7.09 to 10.98] | 8.86 [8.66 to 10.70] | 118.76 [116.91 to 133.53] | 127.36 [122.53 to 147.92] | 283.70 [282.93 to 284.52] | 5 |
| off again | 32.97 [32.12 to 33.86] | 2.32 [2.20 to 2.41] | 2.38 [2.25 to 2.56] | 2.73 [2.66 to 3.04] | 8.79 [8.45 to 9.13] | 44.36 [42.41 to 46.84] | 50.21 [48.48 to 51.32] | 282.00 [281.41 to 282.11] | 5 |

### with drawing, media-grid-zoom

| run | process ms | main ms | frame p95 | frame p99 | shown median | shown p95 | shown p99 | peak MB | n |
|---|---|---|---|---|---|---|---|---|---|
| off | 66.71 [64.67 to 68.64] | 4.00 [3.85 to 4.18] | 4.62 [4.12 to 4.89] | 8.44 [7.81 to 9.31] | 32.00 [31.06 to 33.18] | 44.29 [43.04 to 46.57] | 54.45 [52.73 to 56.91] | 330.79 [330.57 to 340.34] | 5 |
| on | 67.21 [64.36 to 70.45] | 3.22 [3.00 to 3.43] | 11.87 [9.55 to 13.31] | 18.46 [15.28 to 21.14] | 88.46 [86.25 to 92.89] | 112.11 [107.92 to 119.95] | 122.76 [120.49 to 151.25] | 335.18 [334.19 to 339.35] | 5 |
| off again | 65.48 [64.26 to 68.24] | 3.89 [3.78 to 4.18] | 4.42 [4.17 to 4.73] | 7.83 [7.64 to 8.92] | 31.71 [30.97 to 33.11] | 44.67 [41.92 to 44.83] | 50.39 [49.46 to 54.83] | 330.98 [330.49 to 333.53] | 5 |

### with drawing, search-typing

| run | process ms | main ms | frame p95 | frame p99 | shown median | shown p95 | shown p99 | peak MB | n |
|---|---|---|---|---|---|---|---|---|---|
| off | 12.43 [11.14 to 12.91] | 3.91 [3.46 to 4.03] | 8.17 [7.36 to 8.73] | 11.92 [11.23 to 13.98] | 8.18 [7.25 to 8.85] | 18.80 [16.89 to 19.32] | 22.74 [20.21 to 23.37] | 201.75 [200.59 to 206.52] | 5 |
| on | 12.01 [11.12 to 13.04] | 2.19 [2.06 to 2.38] | 7.69 [7.56 to 8.79] | 11.70 [11.12 to 12.48] | 8.01 [7.52 to 8.95] | 21.07 [19.25 to 22.72] | 23.35 [23.07 to 26.89] | 203.37 [200.11 to 203.95] | 5 |
| off again | 12.01 [11.14 to 12.25] | 3.73 [3.51 to 3.84] | 7.52 [7.49 to 8.02] | 11.70 [11.28 to 12.53] | 8.00 [7.29 to 8.09] | 18.13 [17.29 to 18.82] | 21.78 [19.88 to 22.97] | 200.79 [200.42 to 202.44] | 5 |

### with drawing, sticker-grid-fling

| run | process ms | main ms | frame p95 | frame p99 | shown median | shown p95 | shown p99 | peak MB | n |
|---|---|---|---|---|---|---|---|---|---|
| off | 10.89 [10.66 to 11.07] | 2.24 [2.18 to 2.30] | 2.57 [2.44 to 2.78] | 3.01 [2.82 to 3.09] | 10.61 [10.24 to 10.79] | 11.80 [11.51 to 12.29] | 12.55 [12.17 to 14.66] | 254.01 [251.91 to 258.16] | 5 |
| on | 10.99 [10.73 to 11.09] | 1.41 [1.35 to 1.46] | 2.49 [2.46 to 2.60] | 2.84 [2.78 to 3.01] | 10.73 [10.43 to 10.88] | 11.84 [11.41 to 12.04] | 12.99 [12.02 to 13.77] | 261.52 [261.45 to 261.84] | 5 |
| off again | 10.80 [10.53 to 11.10] | 2.21 [2.15 to 2.29] | 2.58 [2.45 to 2.70] | 3.07 [2.89 to 3.17] | 10.45 [10.21 to 10.84] | 11.99 [11.31 to 12.41] | 12.73 [11.66 to 13.15] | 253.98 [251.79 to 254.24] | 5 |

### LP_NO_RAST=1, chat-fling-live

| run | process ms | main ms | frame p95 | frame p99 | shown median | shown p95 | shown p99 | peak MB | n |
|---|---|---|---|---|---|---|---|---|---|
| off | 6.97 [6.78 to 7.10] | 2.80 [2.68 to 2.88] | 2.43 [2.34 to 2.52] | 3.24 [3.10 to 3.30] | 5.53 [5.48 to 5.71] | 7.62 [7.44 to 8.00] | 9.45 [9.11 to 9.82] | 244.29 [243.88 to 245.78] | 5 |
| on | 6.97 [6.82 to 7.16] | 1.39 [1.37 to 1.44] | 2.41 [2.31 to 2.57] | 3.18 [3.15 to 3.34] | 5.66 [5.46 to 5.80] | 7.76 [7.45 to 8.18] | 12.32 [11.46 to 12.79] | 246.18 [245.40 to 246.51] | 5 |
| off again | 6.93 [6.79 to 7.20] | 2.79 [2.73 to 2.85] | 2.42 [2.36 to 2.48] | 3.19 [3.14 to 3.28] | 5.62 [5.42 to 5.76] | 7.55 [7.38 to 8.27] | 9.43 [8.52 to 9.50] | 244.70 [243.93 to 245.65] | 5 |

### LP_NO_RAST=1, media-grid-fling

| run | process ms | main ms | frame p95 | frame p99 | shown median | shown p95 | shown p99 | peak MB | n |
|---|---|---|---|---|---|---|---|---|---|
| off | 9.58 [9.23 to 10.28] | 2.26 [2.13 to 2.42] | 2.34 [2.27 to 2.50] | 2.69 [2.62 to 4.66] | 4.51 [4.46 to 4.71] | 5.75 [5.15 to 6.91] | 7.80 [6.98 to 10.80] | 276.14 [275.62 to 277.10] | 5 |
| on | 9.70 [9.24 to 9.76] | 1.45 [1.38 to 1.49] | 2.37 [2.17 to 2.43] | 2.67 [2.59 to 2.87] | 4.70 [4.48 to 4.78] | 5.78 [5.66 to 6.00] | 9.18 [9.05 to 9.49] | 279.95 [277.43 to 282.75] | 5 |
| off again | 10.10 [9.55 to 10.33] | 2.46 [2.26 to 2.50] | 2.55 [2.36 to 2.61] | 2.99 [2.69 to 3.73] | 4.86 [4.55 to 5.00] | 6.03 [5.63 to 6.53] | 7.53 [7.23 to 10.07] | 275.61 [273.11 to 276.68] | 5 |

### LP_NO_RAST=1, media-grid-zoom

| run | process ms | main ms | frame p95 | frame p99 | shown median | shown p95 | shown p99 | peak MB | n |
|---|---|---|---|---|---|---|---|---|---|
| off | 11.63 [11.39 to 12.06] | 3.80 [3.77 to 4.03] | 4.16 [4.07 to 5.51] | 7.95 [7.85 to 8.40] | 4.91 [4.80 to 5.07] | 9.92 [9.72 to 11.22] | 17.00 [16.50 to 17.69] | 322.75 [322.03 to 325.18] | 5 |
| on | 11.52 [11.40 to 11.57] | 2.94 [2.87 to 2.94] | 4.04 [3.96 to 4.24] | 7.64 [7.55 to 8.20] | 4.95 [4.89 to 5.02] | 10.92 [10.42 to 11.09] | 19.02 [15.46 to 20.18] | 326.35 [323.83 to 327.63] | 5 |
| off again | 11.40 [11.08 to 12.43] | 3.74 [3.65 to 4.04] | 4.13 [4.02 to 4.53] | 7.97 [7.54 to 8.64] | 4.69 [4.64 to 5.13] | 9.77 [9.25 to 10.38] | 16.58 [15.46 to 18.64] | 322.85 [319.77 to 324.40] | 5 |

### LP_NO_RAST=1, search-typing

| run | process ms | main ms | frame p95 | frame p99 | shown median | shown p95 | shown p99 | peak MB | n |
|---|---|---|---|---|---|---|---|---|---|
| off | 7.01 [6.84 to 8.24] | 3.48 [3.41 to 4.08] | 7.69 [7.44 to 8.10] | 11.46 [10.87 to 12.70] | 5.14 [5.05 to 6.04] | 12.28 [11.81 to 14.54] | 16.07 [15.47 to 18.88] | 197.90 [197.18 to 199.83] | 5 |
| on | 7.11 [7.01 to 7.90] | 2.11 [2.06 to 2.30] | 7.69 [7.37 to 8.51] | 11.53 [11.46 to 12.15] | 5.36 [5.29 to 5.92] | 13.15 [12.82 to 14.20] | 16.23 [15.70 to 20.11] | 199.84 [198.78 to 201.18] | 5 |
| off again | 7.35 [6.79 to 8.24] | 3.64 [3.40 to 4.09] | 7.61 [7.18 to 8.96] | 11.36 [11.10 to 13.45] | 5.33 [5.07 to 6.12] | 12.98 [12.15 to 14.14] | 16.45 [15.33 to 18.31] | 197.94 [197.81 to 199.82] | 5 |

### LP_NO_RAST=1, sticker-grid-fling

| run | process ms | main ms | frame p95 | frame p99 | shown median | shown p95 | shown p99 | peak MB | n |
|---|---|---|---|---|---|---|---|---|---|
| off | 3.71 [3.47 to 3.96] | 2.25 [2.10 to 2.40] | 2.53 [2.43 to 2.85] | 3.08 [2.82 to 3.27] | 4.93 [4.58 to 5.37] | 6.10 [5.57 to 6.41] | 6.86 [6.05 to 7.35] | 252.23 [252.17 to 252.38] | 5 |
| on | 3.52 [3.41 to 4.02] | 1.38 [1.31 to 1.53] | 2.40 [2.28 to 2.87] | 2.70 [2.64 to 3.32] | 4.76 [4.55 to 5.40] | 5.67 [5.40 to 6.83] | 6.70 [6.48 to 7.79] | 259.44 [257.36 to 259.76] | 5 |
| off again | 3.70 [3.46 to 3.89] | 2.24 [2.11 to 2.35] | 2.59 [2.43 to 2.81] | 3.00 [2.83 to 3.32] | 4.88 [4.66 to 5.18] | 6.05 [5.55 to 6.57] | 6.56 [6.20 to 7.30] | 252.21 [251.47 to 252.48] | 5 |

## 4b. Scatter of off against off, all threads, and off against real main
`all.sh wallk:SCENE` (wallk is a copy of the same package). Sum of the second run minus the first: chat +0.053, zoom -0.041, stickers +0.106, media fling -0.071, search -0.024 M. Against that, on minus off is +0.157 in the chat, +0.128 in the media fling and +0.049 in the search: a little outside the scatter of these two runs, 0.8 % at most. Zoom is inside it, stickers are 0.133 less.

Main thread of main itself, `count.sh main:SCENE` (host library of fe095f75 with mark.patch only, same Swift program, because nothing but Devkit/gpui differs), mean of 240 steps: chat 8.155, zoom 12.363, stickers 8.089, media fling 4.944, search 10.329. Off is 8.110, 12.353, 8.089, 4.979, 10.283: within 0.05 M. A second run of off in the chat gave 8.112.

Step 5 of the chat without the thread (128 M, kept part of a second run): 117.9 M are in WgpuRenderer::draw, 77.9 M of them create_render_pipeline and 37.8 M create_shader_module. A pipeline is made at its first use. With the thread the main thread does not pay for it.

## 4. All threads together, M instructions per step
`all.sh wall:SCENE wall:SCENE:LOOM_FLIGHT=7:GPUI_RENDERER=cpu:LOOM_APART_STATS=1`: callgrind, sum of all thread files, (run of 240 steps minus run of 1 step) / 239, LP_NO_RAST=1 on both sides.

| scene | off main | off others | off sum | on main | on others | on sum | sum on - off | jobs = presented (240 / 1 step) |
|---|---|---|---|---|---|---|---|---|
| chat-fling-live | 7.829 | 11.220 | 19.048 | 4.129 | 15.076 | 19.205 | +0.157 | 307 / 92 |
| media-grid-zoom | 14.858 | 35.204 | 50.063 | 12.924 | 37.111 | 50.035 | -0.028 | 305 / 5 |
| sticker-grid-fling | 8.521 | 1.494 | 10.015 | 6.150 | 3.732 | 9.882 | -0.133 | 482 / 387, so only 95 more frames than the run of 1 step: not a cost per step |
| media-grid-fling | 5.586 | 23.046 | 28.632 | 4.107 | 24.652 | 28.760 | +0.128 | 316 / 42 |
| search-typing | 11.674 | 8.104 | 19.778 | 6.487 | 13.340 | 19.827 | +0.049 | 360 / 27 |

In every run the last job number is the number presented. The number of jobs is not the same in every run of a scene (zoom 305 and 306, media fling 314 and 316, stickers 482 and 490, search 360 and 361): photos and stickers arrive at another frame. The run of 1 step still draws after its end while things settle, so the subtraction takes away a little too much, the same on both sides. The scatter of off against off follows.

## 3b. Pictures of the other four scenes: equal
Same command as 3a. Off again against off and on against off: 240 of 240 steps equal, byte for byte, in every one. Jobs sent and presented: media-grid-zoom 306 of 306, sticker-grid-fling 490 of 490, media-grid-fling 314 of 314, search-typing 361 of 361. No effect item left out.

## 2b. Main thread, all five scenes, M instructions per step (mean of all 240 steps)
`count.sh wall:SCENE wall:SCENE:LOOM_FLIGHT=7:GPUI_RENDERER=cpu:LOOM_APART_STATS=1`

| scene | off mean | on mean | less | off median | on median | off p99 | on p99 |
|---|---|---|---|---|---|---|---|
| chat-fling-live | 8.110 | 4.050 | 4.06 (3.56 without step 5) | 7.630 | 2.893 | 22.06 | 15.35 |
| media-grid-zoom | 12.353 | 10.831 | 1.52 | 11.712 | 10.763 | 39.16 | 35.85 |
| sticker-grid-fling | 8.089 | 5.607 | 2.48 | 9.610 | 6.881 | 17.48 | 12.32 |
| media-grid-fling | 4.979 | 3.619 | 1.36 | 4.197 | 2.888 | 9.64 | 7.69 |
| search-typing | 10.283 | 6.124 | 4.16 | 7.629 | 2.758 | 50.33 | 45.58 |

## 3a. Pictures, chat-fling-live: equal
`window.sh chat-fling-live wall wall+ wall:LOOM_FLIGHT=7:GPUI_RENDERER=cpu:LOOM_APART_WAIT=1:LOOM_APART_STATS=1:LOOM_APART_LOST=1`, read from the X server. Off again against off 240 of 240 steps equal, on against off 240 of 240, byte for byte. Each run has 236 different pictures. 307 jobs sent, 307 presented, no effect item left out.

## 2a. Main thread, chat-fling-live, M instructions per step (all 240 steps)
`count.sh wall:chat-fling-live wall:chat-fling-live:LOOM_FLIGHT=7:GPUI_RENDERER=cpu:LOOM_APART_STATS=1`

| | mean | median | p95 | p99 | max |
|---|---|---|---|---|---|
| off | 8.110 | 7.630 | 15.37 | 22.06 | 128.21 |
| on | 4.050 | 2.893 | 10.79 | 15.35 | 15.66 |

4.06 M less by the mean, but step 5 of off alone is 128 M (3.57 M with the thread): 0.52 M of the difference is this one step, whose cause is not looked at. Without step 5 on both sides: 7.608 to 4.052, 3.56 M less. The limit was 1.0 M. The driver (lavapipe) is part of these numbers, its drawing is off (LP_NO_RAST=1). Of off, Window::draw is 1.73 M and WgpuRenderer::draw 2.40 M, both are 0 on the main thread with the thread on.

## 1. Compiles
Commit 1170c5e7 (`check-wall-1`) = 9b9f882e plus Cargo.lock only. 9b9f882e needs no change in code. The lock gains the one package loom_x11_surface and two dependency lines of the host crate (gpui_renderer_wgpu, already in the lock, and loom_x11_surface).
Command: `prepare.sh check-wall-1 wall`. Swift 6.2.3 from the docker image swift:6.2.3-noble (download.swift.org is blocked here), Rust 1.100.0, 4 cores, Ubuntu 24.04.

## Not run
The tests of the package (cargo test, swift test), Wayland, a real graphics card, scenes other than the five. Off is the branch without the variable; its main thread was compared with real main (4b), its pictures, times and memory were not.
