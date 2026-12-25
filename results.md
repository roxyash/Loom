# KEY wall, results on x86_64 (newest first)

Runs are named: off = `wall:SCENE`, on = `wall:SCENE:LOOM_FLIGHT=7:GPUI_RENDERER=cpu`. All of commit 1170c5e7.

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
