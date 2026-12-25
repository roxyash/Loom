# KEY joint, results on x86_64 (newest first)

Modes of one build of commit 4d1b2330 (`check-joint-0`), scene media-grid-zoom:
- off: no switch
- zoom: LOOM_FLIGHT=5 LOOM_FLIGHT_SPLICE=1 LOOM_FLIGHT_WHEEL=1 LOOM_FLIGHT_ROWS=1
- both: zoom plus LOOM_APART=1 GPUI_RENDERER=cpu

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
