# KEY joint, results on x86_64 (newest first)

Modes of one build of commit 4d1b2330 (`check-joint-0`), scene media-grid-zoom:
- off: no switch
- zoom: LOOM_FLIGHT=5 LOOM_FLIGHT_SPLICE=1 LOOM_FLIGHT_WHEEL=1 LOOM_FLIGHT_ROWS=1
- both: zoom plus LOOM_APART=1 GPUI_RENDERER=cpu

## 1. Compiles
Command: `prepare.sh origin/check-joint-0 joint`, no change in code. Swift 6.2.3 from the docker image swift:6.2.3-noble, 4 cores Intel Xeon 2.10 GHz in a virtual machine, Ubuntu 24.04. LOOM_HOST_AVX2=0 as in prepare.sh, so the host library is the plain x86-64 one.
