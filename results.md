# KEY clock: where the time of the main thread goes

Newest first. Times are ms per step of the main thread, 240 steps, cores 2 and 3, nothing else running, unless a line says otherwise.

## 0. State
check-mix-2 d8b826d7: building, since 17:20 UTC. The split of the time (step 3) is being read meanwhile.

## 2. First table: main and the three candidates against GTK 4.20 (17:03 to 17:09 UTC)

`scripts/candidates.sh`, 5 rounds in turns, cores 2 and 3, nothing else running. "loom" = main bed25979, "candidate" = 5713b46a in the fling, c888aafc in the zoom, e31b8079 in the search. Raw: data/candidates. All ratios are the median of the ratios of one round (least to greatest), so they can differ a little from the quotient of the two medians.

| scene | condition | candidate / GTK | |
|---|---|---|---|
| media-grid-zoom | main thread mean | 1.92 | not met |
| media-grid-zoom | all threads mean | 1.21 | not met |
| media-grid-zoom | all threads p99 | 1.21 | not met |
| media-grid-zoom | peak memory | 0.87 | met |
| media-grid-fling | main thread mean | 1.18 | not met |
| media-grid-fling | all threads mean | 0.30 | met |
| media-grid-fling | all threads p99 | 0.28 | met |
| media-grid-fling | peak memory | 0.77 | met |
| search-typing | main thread mean | 1.16 | not met |
| search-typing | all threads mean | 0.91 | met |
| search-typing | all threads p99 | 0.62 | met |
| search-typing | peak memory | 0.88 | met |

- This machine is faster than the one of verify-gtk and gives other ratios: fling 1.18 here, 1.40 there (17a7a1e3), search 1.16 and 1.31. Only ratios of one session may be compared.
- In the fling the peak memory of the candidate is 9 MB above main in the median, but single plays of main reached 284 MB too (loom 1, 284 MB). In the search it is 10 MB above (that package stands on a newer main, the cause was not looked for).
- In search round 1 GTK compiled or drew more than in the others (21.99 against 10.3 to 10.7 ms in all threads), so the least ratios of that scene come from that round.

| scene | value | candidate | loom | candidate / loom | gtk-4.20 | candidate / gtk-4.20 |
|---|---|---|---|---|---|---|
| media-grid-fling | main thread, median | 1.03 | 1.46 | 0.68 (0.66 to 0.74) | 0.64 | 1.59 (1.56 to 1.65) |
| media-grid-fling | main thread, mean | 1.42 | 1.77 | 0.76 (0.74 to 0.87) | 1.20 | 1.18 (1.11 to 1.28) |
| media-grid-fling | main thread, p95 | 2.96 | 3.20 | 0.87 (0.82 to 1.05) | 2.23 | 1.33 (1.20 to 1.41) |
| media-grid-fling | main thread, p99 | 3.46 | 4.00 | 0.90 (0.86 to 0.95) | 19.96 | 0.17 (0.16 to 0.19) |
| media-grid-fling | all threads but the driver's, mean | 3.35 | 3.59 | 0.90 (0.88 to 0.94) | 1.76 | 1.91 (1.83 to 1.94) |
| media-grid-fling | all threads, mean | 23.52 | 24.51 | 0.93 (0.91 to 1.02) | 78.40 | 0.30 (0.29 to 0.32) |
| media-grid-fling | all threads, p99 | 64.54 | 65.83 | 0.98 (0.93 to 1.03) | 229.61 | 0.28 (0.27 to 0.30) |
| media-grid-fling | threads of the driver, mean | 20.17 | 20.91 | 0.94 (0.91 to 1.04) | 76.63 | 0.26 (0.25 to 0.28) |
| media-grid-fling | peak memory, MB | 283.57 | 274.30 | 1.03 (1.00 to 1.04) | 369.39 | 0.77 (0.77 to 0.77) |
| media-grid-zoom | main thread, median | 1.12 | 3.08 | 0.37 (0.33 to 0.38) | 0.58 | 1.89 (1.68 to 2.03) |
| media-grid-zoom | main thread, mean | 1.56 | 3.26 | 0.49 (0.46 to 0.51) | 0.82 | 1.92 (1.65 to 1.99) |
| media-grid-zoom | main thread, p95 | 4.35 | 5.18 | 0.84 (0.78 to 0.94) | 1.69 | 2.74 (2.15 to 2.97) |
| media-grid-zoom | main thread, p99 | 9.25 | 8.48 | 1.08 (1.00 to 1.18) | 5.34 | 1.82 (1.39 to 1.84) |
| media-grid-zoom | all threads but the driver's, mean | 4.45 | 6.14 | 0.74 (0.70 to 0.76) | 1.64 | 2.77 (2.53 to 2.82) |
| media-grid-zoom | all threads, mean | 46.98 | 48.80 | 0.98 (0.94 to 0.99) | 39.31 | 1.21 (1.12 to 1.23) |
| media-grid-zoom | all threads, p99 | 78.27 | 78.56 | 1.01 (0.89 to 1.05) | 64.34 | 1.21 (0.99 to 1.24) |
| media-grid-zoom | threads of the driver, mean | 42.53 | 42.65 | 1.01 (0.97 to 1.02) | 37.67 | 1.14 (1.06 to 1.16) |
| media-grid-zoom | peak memory, MB | 326.61 | 325.31 | 1.00 (0.99 to 1.01) | 374.72 | 0.87 (0.86 to 0.87) |
| search-typing | main thread, median | 2.04 | 2.21 | 0.93 (0.91 to 0.99) | 1.31 | 1.56 (1.55 to 1.63) |
| search-typing | main thread, mean | 2.59 | 2.75 | 0.94 (0.91 to 0.98) | 2.25 | 1.16 (1.12 to 1.20) |
| search-typing | main thread, p95 | 7.17 | 7.22 | 0.99 (0.91 to 1.09) | 4.19 | 1.76 (1.47 to 1.96) |
| search-typing | main thread, p99 | 10.60 | 10.80 | 0.98 (0.90 to 1.15) | 23.01 | 0.46 (0.41 to 0.58) |
| search-typing | all threads but the driver's, mean | 2.60 | 2.75 | 0.94 (0.91 to 0.98) | 2.25 | 1.16 (1.13 to 1.20) |
| search-typing | all threads, mean | 9.72 | 9.90 | 0.99 (0.96 to 1.05) | 10.63 | 0.91 (0.47 to 0.94) |
| search-typing | all threads, p99 | 22.84 | 22.77 | 0.96 (0.94 to 1.09) | 35.82 | 0.62 (0.26 to 0.66) |
| search-typing | threads of the driver, mean | 7.13 | 7.14 | 1.00 (0.98 to 1.08) | 8.37 | 0.85 (0.39 to 0.88) |
| search-typing | peak memory, MB | 210.48 | 200.22 | 1.05 (1.05 to 1.08) | 239.27 | 0.88 (0.87 to 0.88) |

### 3a. User and system time, page faults, switches (same runs)
| scene | side | thread clock, ms | user, ms | system, ms | minor faults | major faults | voluntary switches | involuntary switches |
|---|---|---|---|---|---|---|---|---|
| media-grid-fling | loom | 1.77 | 1.63 | 0.16 | 2.15 | 0.00 | 3.82 | 0.12 |
| media-grid-fling | candidate | 1.42 | 1.31 | 0.12 | 2.22 | 0.00 | 3.80 | 0.08 |
| media-grid-fling | gtk-4.20 | 1.20 | 0.90 | 0.27 | 50.56 | 0.00 | 5.50 | 0.13 |
| media-grid-zoom | loom | 3.26 | 3.00 | 0.22 | 28.41 | 0.00 | 3.67 | 0.29 |
| media-grid-zoom | candidate | 1.56 | 1.35 | 0.23 | 28.91 | 0.00 | 3.73 | 0.22 |
| media-grid-zoom | gtk-4.20 | 0.82 | 0.55 | 0.29 | 75.95 | 0.00 | 4.99 | 0.09 |
| search-typing | loom | 2.75 | 2.62 | 0.15 | 9.54 | 0.00 | 3.86 | 0.04 |
| search-typing | candidate | 2.59 | 2.48 | 0.14 | 9.60 | 0.00 | 3.88 | 0.03 |
| search-typing | gtk-4.20 | 2.25 | 1.99 | 0.25 | 21.57 | 0.00 | 5.28 | 0.10 |

**The kernel is not what LoomDesktop pays more for.** In every scene its system time, page faults and switches are below GTK's. User and system come from the tick of 250 Hz, only the sum over a run means something.

## 1. Packages (step 1)
| name | commit | state |
|---|---|---|
| main | bed2597945bfa048617b45770abc6ebe97177810 | built |
| zoom | c888aafcd2a53915c0917402905dae01c510a71e (check-wheel-10) | built |
| fling | 5713b46a506ca887e3b5cb6a28ebd86658359611 (check-fling-4) | built |
| search | e31b807997e363055fd453c5134d16b720ca207e (check-search-1, on 7b555569) | built |
| GTK | program of origin/native-linux-final 2de1abd5, GTK 4.20.1 and Mesa 25.2.8 of Ubuntu 25.10 | built, plays |

The search package stands on a newer main than bed25979, its difference to main also holds the commits between the two.
Changes to the setup of verify-gtk: the frame meter also writes getrusage(RUSAGE_THREAD) at every mark (scripts/meter.cpp), for every side. There are no hardware counters on this machine (`perf stat`: cycles, instructions, cache-misses not supported), so perf uses cpu-clock.
