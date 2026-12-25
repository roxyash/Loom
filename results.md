# KEY joint, results on x86_64 (newest first)

Modes of one build of commit 4d1b2330 (`check-joint-0`), scene media-grid-zoom:
- off: no switch
- zoom: LOOM_FLIGHT=5 LOOM_FLIGHT_SPLICE=1 LOOM_FLIGHT_WHEEL=1 LOOM_FLIGHT_ROWS=1
- both: zoom plus LOOM_APART=1 GPUI_RENDERER=cpu

## 5. The answer
1. Main-thread CPU falls in time as it does in instructions: 3.63 to 0.80 ms per step (78% less), instructions 11.42 to 2.23 M (80% less). Its p99 falls too, 9.64 to 7.70 ms.
2. Process time per frame does not rise. With the software driver drawing, both is lower than off in all 7 rounds (median 4.7 ms of 57), but off against off scatters by -7.0 to +2.9 ms, so that is no result. With drawing switched off it is 2.0 ms lower, the same as zoom alone: the thread itself saves nothing in the sum.
3. The p99 of frameMs, which tools/arena would read as the tail, DOES rise with the software driver: 7.3 to 16.1 ms, in every round. It is waiting, not work, and it is gone when the driver draws nothing (7.0 off, 7.8 both, inside the scatter). tools/arena itself judges p95, which is inside the scatter.
4. Memory: 4.6 MB more at the peak (median, rounds 0.9 to 9.5; off against off -3.8 to +1.9), on 334 MB.
5. Left for us in processMs of off: 3.7 of 58.8 ms. The driver has 51.4, the pictures of the bench 3.8. zoom leaves 1.4 of ours, both 1.3. Even at zero the process could be only about 6% cheaper than off on this machine.

## 4. Profile (perf 6.8, CPU clock at 499 Hz, one run per mode)
`profile.sh MODE 499`; this machine has no hardware counters. Only samples between the two clock reads of the bench. A sample in libc or the kernel belongs to its nearest caller with an owner. ms per frame = share times processMs of that run.

| | off | zoom | both |
|---|---|---|---|
| processMs / frames of the run | 58.8 | 56.4 | 53.1 |
| software Vulkan driver | 51.4 (87.3%) | 51.4 (91.2%) | 48.3 (91.0%) |
| bench photos | 3.75 (6.4%) | 3.51 (6.2%) | 3.48 (6.5%) |
| ours | 3.70 (6.3%) | 1.45 (2.6%) | 1.31 (2.5%) |
| ours, main thread | 3.68 | 1.45 | 0.68 |
| ours, loom-render | - | - | 0.60 |

- "Photo decoder" is not a decoder of a file format in this scene: it is BenchPictures, which makes and scales the photos in Swift on a dispatch queue.
- wgpu and gpui count as ours. A native program that draws with Vulkan has the driver share as well; that it would be equally large is the assumption of the task, not measured.
- Full tables in perf/*.txt, samples in perf/*.script.gz.

## 3. User, system, switches, memory (same runs as 2)
Difference to the mean of the two off runs of the same round, median [min to max]. Last column: off again minus off.

| | off | both | both minus off | off again minus off |
|---|---|---|---|---|
| user ms/frame | 54.30 | 51.00 | -4.02 [-11.15 to -2.13] | -0.14 [-7.09 to 3.07] |
| system ms/frame | 3.46 | 2.76 | -0.49 [-0.74 to -0.10] | -0.16 [-0.52 to 0.58] |
| voluntary switches/frame | 25.3 | 25.9 | +0.07 [-0.46 to 1.35] | +0.03 [-0.33 to 1.86] |
| involuntary switches/frame | 4.2 | 9.4 | +5.17 [4.71 to 5.69] | -0.02 [-0.40 to 0.48] |
| VmHWM at exit, MB | 341.6 | 346.7 | +4.59 [-4.37 to 7.94] | +0.61 [-1.98 to 2.54] |
| RssAnon at step 260, MB | 98.0 | 104.2 | +5.89 [3.99 to 7.40] | -0.07 [-2.34 to 2.40] |
| RssShmem at step 260, MB | 70.0 | 70.2 | +0.16 [-7.85 to 0.16] | 0 |

- The wake-ups and the second connection cost no system time that can be seen. What rises is involuntary switches; without drawing the rise is only 0.39 per frame.
- The extra memory is RssAnon. There is no second set of window buffers: RssShmem is the same.
- RssShmem at exit is 0 in both only because the thread has closed its renderer by then, so compare step 260 and not the exit.
- NOT measured: CPU and memory of the X server itself.

## 2b. The same rounds with LP_NO_RAST=1 (the driver draws nothing)
Added to separate our own cost from the software driver. `LP_NO_RAST=1 times.sh norast 7`

| | off | zoom | both | off again | both minus off, by round | off again minus off |
|---|---|---|---|---|---|---|
| processMs / frames | 11.62 | 9.47 | 9.53 | 11.31 | -1.99 [-2.46 to -1.86] | -0.16 [-1.74 to 0.57] |
| main CPU per step | 3.34 | 1.49 | 0.73 | 3.16 | -2.55 [-2.78 to -2.37] | -0.17 [-0.70 to 0.26] |
| frameMs p95 | 4.21 | 2.74 | 2.32 | 4.16 | -1.71 [-2.07 to -1.35] | +0.18 [-1.49 to 0.43] |
| frameMs p99 | 6.98 | 7.96 | 7.75 | 7.10 | +0.35 [-1.03 to 1.88] | +0.19 [-4.14 to 2.31] |
| peak MB | 329.3 | 331.3 | 332.8 | 329.0 | +2.91 [1.85 to 6.85] | +0.56 [-3.87 to 3.15] |

## 2. Rounds: 7 in turns off, zoom, both, off again
`times.sh main 7`: the program on cores 0 and 1, X server and hold on 2 and 3, nothing else running. Median [min to max], ms or MB.

| | off | zoom | both | off again |
|---|---|---|---|---|
| processMs / frames | 57.41 [55.10 to 71.85] | 56.33 [53.32 to 65.35] | 53.99 [50.97 to 57.24] | 57.56 [55.06 to 66.65] |
| main CPU per step | 3.63 [3.38 to 5.10] | 1.76 [1.63 to 2.25] | 0.80 [0.75 to 0.86] | 3.66 [3.45 to 4.63] |
| main CPU p95 | 6.22 [5.39 to 7.93] | 5.09 [4.62 to 6.06] | 2.60 [2.35 to 4.04] | 6.11 [5.48 to 8.00] |
| main CPU p99 | 9.64 [9.40 to 12.85] | 10.53 [10.05 to 14.25] | 7.70 [7.11 to 8.87] | 9.69 [9.51 to 11.51] |
| frameMs p95 | 4.15 [3.93 to 6.09] | 2.60 [2.33 to 3.48] | 4.89 [2.16 to 5.94] | 4.75 [3.86 to 5.92] |
| frameMs p99 | 7.28 [6.70 to 9.49] | 7.79 [7.04 to 11.35] | 16.13 [15.28 to 18.55] | 7.27 [7.01 to 8.44] |
| peakMegabytes | 334.1 [331.9 to 338.0] | 335.3 [332.8 to 336.0] | 339.3 [335.0 to 343.6] | 334.2 [333.8 to 335.4] |
| wall ms per frame | 37.47 [35.87 to 48.53] | 36.87 [35.33 to 41.67] | 28.53 [27.07 to 30.60] | 37.53 [36.00 to 44.40] |

- The first three rounds were slower in all modes, so compare within a round (logs/times-main-table.txt).
- zoom alone raises the main CPU p99 a little: +0.72 [0.53 to 2.07] against -0.11 [-1.34 to 0.30] of off against off. Without drawing this is inside the scatter.
- Why frameMs p99 doubles in both: in the 12 slowest frames of each run the stage "frame" takes 8.9 ms on the wall and 0.2 ms of CPU, and "painter" 9.4 against 4.0. The first fits main waiting in the send to the channel of 1 while the thread is busy, the second fits main losing its core to the rasteriser. That reading comes from the stages and the code, the send was not timed by itself. In off the wait for the driver lies outside frameMs, in "idle".
- Frames are not lost: calls of xcb_put_image inside the measured part, one extra run each with shows.c: off 258, zoom 258, both 256, all 1808x1360.
- The driver threads take less CPU in both (44.8 against 45.9 ms, inside the scatter). The cause was not looked for.
- Only two cores for the program. Four were not tried; with more cores the wait may be shorter.
- Pictures were not compared again here.

## 1b. The modes switch: main thread, M instructions per step, all 240 steps
`count.sh` with the three runs in logs/count.cmd (LP_NO_RAST=1, callgrind), raw numbers in frames/.

| | mean | median | p95 | p99 | max |
|---|---|---|---|---|---|
| off | 11.420 | 10.826 | 17.94 | 35.82 | 42.55 |
| zoom | 3.791 | 2.326 | 9.07 | 38.36 | 44.67 |
| both | 2.233 | 0.751 | 8.45 | 34.57 | 38.94 |

both: 306 jobs sent, 306 presented by its own counter.

## 1. Compiles
Command: `prepare.sh origin/check-joint-0 joint`, no change in code. Swift 6.2.3 from the docker image swift:6.2.3-noble, 4 cores Intel Xeon 2.10 GHz in a virtual machine, Ubuntu 24.04. LOOM_HOST_AVX2=0 as in prepare.sh, so the host library is the plain x86-64 one.
