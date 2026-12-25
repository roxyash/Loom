# KEY wall, results on x86_64 (newest first)

Runs are named: off = `wall:SCENE`, on = `wall:SCENE:LOOM_FLIGHT=7:GPUI_RENDERER=cpu`. All of commit 1170c5e7.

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
