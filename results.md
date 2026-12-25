# KEY gtk: LoomDesktop against GTK 4

LoomDesktop: TelegramMessenger/Loom main bed2597945bfa048617b45770abc6ebe97177810, full package of Devkit/desktop/package.sh (with the x86-64-v3 library), always GPUI_RENDERER=wgpu. GTK program, exporter and frame meter: origin/native-linux-final 2de1abd5b6acb87984655c634585b33ec9d82552. Build: scripts/setup.md.
## 15:45 UTC Report: main and the candidates against GTK 4.20

**No scene meets all conditions, neither with main nor with its candidate.** Peak memory is met everywhere, the p99 of the main thread in the fling and the search. Mean and median of the main thread are not met in any scene.

Each scene has its own candidate: zoom check-wheel-6 3dedac93, fling check-fling-4 17a7a1e3, search check-search-1 ce0ca7ca. They were not joined. main is bed25979. The search candidate stands on the newer main 56fd92cd, so its difference to main also holds the commits between the two. All three compiled without a fix. Pictures were compared by the other sessions, not here.

Ratios of processor time per step, median of the ratios of one round, 5 rounds in turns on cores 2 and 3, nothing else running, all sides on llvmpipe of Mesa 25.2.8 (GPUI_RENDERER=wgpu). Met = at or below 1.00. "Main" in the column head is LoomDesktop of main.

| scene | condition | main / GTK | | candidate / GTK | | candidate / main |
|---|---|---|---|---|---|---|
| media-grid-zoom | main thread, mean | 3.89 | not met | 2.42 | not met | 0.61 |
| media-grid-zoom | main thread, median | 4.93 | not met | 1.84 | not met | 0.35 |
| media-grid-zoom | main thread, p95 | 3.50 | not met | 3.53 | not met | 1.05 |
| media-grid-zoom | main thread, p99 | 1.79 | not met | 1.87 | not met | 1.01 |
| media-grid-zoom | all threads but the driver's | 4.18 | not met | 3.39 | not met | 0.78 |
| media-grid-zoom | the same without the photo worker | 3.89 | not met | 2.43 | not met | 0.61 |
| media-grid-zoom | all threads | 1.10 | not met | 1.09 | not met | 0.98 |
| media-grid-zoom | peak memory | 0.87 | met | 0.87 | met | 1.00 |
| media-grid-fling | main thread, mean | 1.85 | not met | 1.40 | not met | 0.74 |
| media-grid-fling | main thread, median | 2.47 | not met | 1.78 | not met | 0.67 |
| media-grid-fling | main thread, p95 | 1.67 | not met | 1.41 | not met | 0.86 |
| media-grid-fling | main thread, p99 | 0.20 | met | 0.20 | met | 0.91 |
| media-grid-fling | all threads but the driver's | 2.58 | not met | 2.22 | not met | 0.87 |
| media-grid-fling | the same without the photo worker | 1.85 | not met | 1.40 | not met | 0.74 |
| media-grid-fling | all threads | 0.23 | met | 0.23 | met | 0.94 |
| media-grid-fling | peak memory | 0.75 | met | 0.75 | met | 1.00 |
| search-typing | main thread, mean | 1.40 | not met | 1.31 | not met | 0.93 |
| search-typing | main thread, median | 1.82 | not met | 1.71 | not met | 0.93 |
| search-typing | main thread, p95 | 1.98 | not met | 1.93 | not met | 0.95 |
| search-typing | main thread, p99 | 0.49 | met | 0.49 | met | 0.99 |
| search-typing | all threads but the driver's | 1.40 | not met | 1.31 | not met | 0.93 |
| search-typing | the same without the photo worker | 1.40 | not met | 1.31 | not met | 0.93 |
| search-typing | all threads | 0.88 | met | 0.87 | met | 0.98 |
| search-typing | peak memory | 0.86 | met | 0.86 | met | 1.00 |

### Not met by the candidates, largest ratio first
1. media-grid-zoom, main thread, p95: 3.53
2. media-grid-zoom, all threads but the driver's: 3.39
3. media-grid-zoom, the same without the photo worker: 2.43
4. media-grid-zoom, main thread, mean: 2.42
5. media-grid-fling, all threads but the driver's: 2.22
6. search-typing, main thread, p95: 1.93
7. media-grid-zoom, main thread, p99: 1.87
8. media-grid-zoom, main thread, median: 1.84
9. media-grid-fling, main thread, median: 1.78
10. search-typing, main thread, median: 1.71
11. media-grid-fling, main thread, p95: 1.41
12. media-grid-fling, main thread, mean: 1.40
13. media-grid-fling, the same without the photo worker: 1.40
14. search-typing, all threads but the driver's: 1.31
15. search-typing, the same without the photo worker: 1.31
16. search-typing, main thread, mean: 1.31
17. media-grid-zoom, all threads: 1.09

### Not met by main, largest ratio first
1. media-grid-zoom, main thread, median: 4.93
2. media-grid-zoom, all threads but the driver's: 4.18
3. media-grid-zoom, the same without the photo worker: 3.89
4. media-grid-zoom, main thread, mean: 3.89
5. media-grid-zoom, main thread, p95: 3.50
6. media-grid-fling, all threads but the driver's: 2.58
7. media-grid-fling, main thread, median: 2.47
8. search-typing, main thread, p95: 1.98
9. media-grid-fling, the same without the photo worker: 1.85
10. media-grid-fling, main thread, mean: 1.85
11. search-typing, main thread, median: 1.82
12. media-grid-zoom, main thread, p99: 1.79
13. media-grid-fling, main thread, p95: 1.67
14. search-typing, all threads but the driver's: 1.40
15. search-typing, the same without the photo worker: 1.40
16. search-typing, main thread, mean: 1.40
17. media-grid-zoom, all threads: 1.10

### What the numbers say
- Zoom: the candidate brings the median of the main thread from 4.10 to 1.42 ms (GTK 0.76). p95 and p99 stay where they were (6.49 and 11.04 ms, GTK 1.83 and 6.25). So the mean hangs on the painted steps, not on the moved ones any more.
- Fling: main thread mean 2.51 to 1.91 ms, GTK 1.36. Median 2.21 to 1.59 ms, GTK 0.90.
- Search: main thread mean 3.32 to 3.10 ms, GTK 2.38. GTK draws only 207 of the 240 steps, LoomDesktop all 240. In those 207 steps alone the candidate is at 1.21 (mean) and 1.71 (median), so the skipped steps are only a part of it.
- "All threads but the driver's" holds the worker that scales the photos of the bench: about 3.5 ms per step in the zoom and 2.4 in the fling for LoomDesktop, 0.8 and 0.6 for GTK. The two workers are different code (BenchPictures.swift, Pictures.cpp) and belong to the bench, not to the framework. The row without that worker is the fairer one. On both sides nearly all the rest is the main thread.
- The noise, main against main again, is in the full table below. In the fling single rounds of main lie up to a fifth apart.
- Step 7: the GTK program has no chat-fling-live and no sticker-grid-fling (Scenes.cpp), so they were not measured.
- Read section 2 beside this: GTK does less work than the scene asks for in more places than it does more.

### All values
| scene | value | loom | loom-again | loom / loom-again | gtk-4.20 | loom / gtk-4.20 |
|---|---|---|---|---|---|---|
| media-grid-fling | main thread, median | 2.21 | 2.31 | 1.00 (0.83 to 1.18) | 0.90 | 2.47 (2.23 to 3.26) |
| media-grid-fling | main thread, mean | 2.51 | 2.60 | 1.00 (0.84 to 1.18) | 1.36 | 1.85 (1.70 to 2.34) |
| media-grid-fling | main thread, p95 | 3.91 | 4.00 | 0.98 (0.88 to 1.26) | 2.40 | 1.67 (1.55 to 2.11) |
| media-grid-fling | main thread, p99 | 4.28 | 4.60 | 0.92 (0.71 to 1.66) | 21.95 | 0.20 (0.19 to 0.33) |
| media-grid-fling | all threads but the driver's, mean | 4.88 | 5.03 | 1.01 (0.87 to 1.18) | 1.91 | 2.58 (2.31 to 3.18) |
| media-grid-fling | all threads, mean | 32.87 | 33.74 | 1.00 (0.88 to 1.16) | 140.94 | 0.23 (0.23 to 0.29) |
| media-grid-fling | all threads, p99 | 92.67 | 99.12 | 1.00 (0.91 to 1.11) | 510.40 | 0.19 (0.17 to 0.26) |
| media-grid-fling | threads of the driver, mean | 27.99 | 28.71 | 1.00 (0.88 to 1.15) | 139.03 | 0.20 (0.20 to 0.25) |
| media-grid-fling | peak memory, MB | 284.07 | 284.62 | 1.00 (0.99 to 1.00) | 376.53 | 0.75 (0.75 to 0.76) |
| media-grid-zoom | main thread, median | 4.10 | 3.96 | 0.97 (0.92 to 1.11) | 0.76 | 4.93 (4.81 to 5.61) |
| media-grid-zoom | main thread, mean | 4.11 | 4.05 | 0.97 (0.89 to 1.10) | 0.99 | 3.89 (3.79 to 4.48) |
| media-grid-zoom | main thread, p95 | 6.46 | 6.60 | 0.98 (0.81 to 1.18) | 1.83 | 3.50 (3.01 to 4.24) |
| media-grid-zoom | main thread, p99 | 11.00 | 10.98 | 1.00 (0.97 to 1.06) | 6.25 | 1.79 (1.76 to 2.00) |
| media-grid-zoom | all threads but the driver's, mean | 7.63 | 7.49 | 0.99 (0.91 to 1.10) | 1.78 | 4.18 (3.97 to 4.65) |
| media-grid-zoom | all threads, mean | 61.38 | 60.58 | 0.98 (0.89 to 1.08) | 53.16 | 1.10 (1.06 to 1.24) |
| media-grid-zoom | all threads, p99 | 98.95 | 102.59 | 0.94 (0.90 to 1.10) | 89.03 | 1.05 (0.92 to 1.25) |
| media-grid-zoom | threads of the driver, mean | 53.75 | 53.09 | 0.98 (0.89 to 1.08) | 51.38 | 1.00 (0.96 to 1.12) |
| media-grid-zoom | peak memory, MB | 334.29 | 333.82 | 1.00 (1.00 to 1.00) | 383.64 | 0.87 (0.86 to 0.87) |
| search-typing | main thread, median | 2.71 | 2.72 | 1.01 (0.96 to 1.03) | 1.49 | 1.82 (1.75 to 1.89) |
| search-typing | main thread, mean | 3.32 | 3.32 | 1.01 (0.96 to 1.02) | 2.38 | 1.40 (1.36 to 1.43) |
| search-typing | main thread, p95 | 8.20 | 8.25 | 1.01 (0.97 to 1.06) | 4.14 | 1.98 (1.92 to 2.26) |
| search-typing | main thread, p99 | 11.69 | 11.97 | 0.98 (0.95 to 1.04) | 24.34 | 0.49 (0.47 to 0.51) |
| search-typing | all threads but the driver's, mean | 3.32 | 3.32 | 1.01 (0.96 to 1.02) | 2.38 | 1.40 (1.37 to 1.43) |
| search-typing | all threads, mean | 10.43 | 10.41 | 1.01 (0.96 to 1.02) | 11.86 | 0.88 (0.85 to 0.90) |
| search-typing | all threads, p99 | 24.77 | 24.79 | 1.01 (0.93 to 1.04) | 38.00 | 0.67 (0.64 to 0.68) |
| search-typing | threads of the driver, mean | 7.11 | 7.09 | 1.01 (0.97 to 1.02) | 9.48 | 0.75 (0.73 to 0.77) |
| search-typing | peak memory, MB | 210.29 | 209.68 | 1.00 (0.99 to 1.01) | 245.77 | 0.86 (0.85 to 0.86) |

| scene | value | candidate | loom | candidate / loom | gtk-4.20 | candidate / gtk-4.20 |
|---|---|---|---|---|---|---|
| media-grid-fling | main thread, median | 1.59 | 2.21 | 0.67 (0.60 to 0.74) | 0.90 | 1.78 (1.47 to 1.97) |
| media-grid-fling | main thread, mean | 1.91 | 2.51 | 0.74 (0.67 to 0.79) | 1.36 | 1.40 (1.28 to 1.58) |
| media-grid-fling | main thread, p95 | 3.43 | 3.91 | 0.86 (0.80 to 0.90) | 2.40 | 1.41 (1.39 to 1.68) |
| media-grid-fling | main thread, p99 | 4.41 | 4.28 | 0.91 (0.75 to 1.03) | 21.95 | 0.20 (0.17 to 0.25) |
| media-grid-fling | all threads but the driver's, mean | 4.26 | 4.88 | 0.87 (0.78 to 0.93) | 1.91 | 2.22 (2.11 to 2.47) |
| media-grid-fling | all threads, mean | 31.28 | 32.87 | 0.94 (0.84 to 0.99) | 140.94 | 0.23 (0.22 to 0.24) |
| media-grid-fling | all threads, p99 | 87.54 | 92.67 | 0.89 (0.84 to 1.02) | 510.40 | 0.19 (0.16 to 0.21) |
| media-grid-fling | threads of the driver, mean | 27.04 | 27.99 | 0.95 (0.85 to 1.00) | 139.03 | 0.20 (0.19 to 0.21) |
| media-grid-fling | peak memory, MB | 284.10 | 284.07 | 1.00 (0.99 to 1.01) | 376.53 | 0.75 (0.75 to 0.76) |
| media-grid-zoom | main thread, median | 1.42 | 4.10 | 0.35 (0.32 to 0.40) | 0.76 | 1.84 (1.75 to 1.95) |
| media-grid-zoom | main thread, mean | 2.48 | 4.11 | 0.61 (0.56 to 0.66) | 0.99 | 2.42 (2.30 to 2.57) |
| media-grid-zoom | main thread, p95 | 6.49 | 6.46 | 1.05 (0.83 to 1.07) | 1.83 | 3.53 (3.24 to 3.66) |
| media-grid-zoom | main thread, p99 | 11.04 | 11.00 | 1.01 (0.99 to 1.06) | 6.25 | 1.87 (1.77 to 2.05) |
| media-grid-zoom | all threads but the driver's, mean | 5.97 | 7.63 | 0.78 (0.74 to 0.85) | 1.78 | 3.39 (3.11 to 3.45) |
| media-grid-zoom | all threads, mean | 59.59 | 61.38 | 0.98 (0.92 to 1.04) | 53.16 | 1.09 (1.04 to 1.18) |
| media-grid-zoom | all threads, p99 | 98.67 | 98.95 | 0.95 (0.90 to 1.03) | 89.03 | 1.05 (0.92 to 1.12) |
| media-grid-zoom | threads of the driver, mean | 53.61 | 53.75 | 1.01 (0.94 to 1.06) | 51.38 | 1.02 (0.97 to 1.10) |
| media-grid-zoom | peak memory, MB | 335.44 | 334.29 | 1.00 (0.99 to 1.01) | 383.64 | 0.87 (0.86 to 0.88) |
| search-typing | main thread, median | 2.56 | 2.71 | 0.93 (0.89 to 0.98) | 1.49 | 1.71 (1.63 to 1.76) |
| search-typing | main thread, mean | 3.10 | 3.32 | 0.93 (0.92 to 0.97) | 2.38 | 1.31 (1.27 to 1.34) |
| search-typing | main thread, p95 | 7.96 | 8.20 | 0.95 (0.90 to 1.01) | 4.14 | 1.93 (1.88 to 2.04) |
| search-typing | main thread, p99 | 11.92 | 11.69 | 0.99 (0.96 to 1.04) | 24.34 | 0.49 (0.47 to 0.52) |
| search-typing | all threads but the driver's, mean | 3.10 | 3.32 | 0.93 (0.92 to 0.97) | 2.38 | 1.31 (1.27 to 1.34) |
| search-typing | all threads, mean | 10.25 | 10.43 | 0.98 (0.97 to 1.03) | 11.86 | 0.87 (0.84 to 0.89) |
| search-typing | all threads, p99 | 24.81 | 24.77 | 1.00 (0.97 to 1.06) | 38.00 | 0.66 (0.63 to 0.71) |
| search-typing | threads of the driver, mean | 7.15 | 7.11 | 1.01 (0.99 to 1.05) | 9.48 | 0.76 (0.73 to 0.78) |
| search-typing | peak memory, MB | 210.22 | 210.29 | 1.00 (0.99 to 1.01) | 245.77 | 0.86 (0.85 to 0.86) |

| scene | side / gtk-4.20 | without driver and photos, mean | main thread, median, steps GTK draws | main thread, mean, the same steps | steps GTK draws |
|---|---|---|---|---|---|
| media-grid-fling | loom | 2.51 / 1.36 = 1.85 | 2.21 / 0.90 = 2.47 | 2.51 / 1.36 = 1.85 | 240 |
| media-grid-fling | candidate | 1.90 / 1.36 = 1.40 | 1.59 / 0.90 = 1.78 | 1.91 / 1.36 = 1.40 | 240 |
| media-grid-zoom | loom | 4.12 / 0.99 = 3.89 | 4.12 / 0.77 = 4.95 | 4.15 / 1.00 = 3.89 | 238 |
| media-grid-zoom | candidate | 2.48 / 0.99 = 2.43 | 1.43 / 0.77 = 1.83 | 2.50 / 1.00 = 2.42 | 238 |
| search-typing | loom | 3.32 / 2.38 = 1.40 | 2.90 / 1.59 = 1.85 | 3.51 / 2.73 = 1.30 | 207 |
| search-typing | candidate | 3.10 / 2.38 = 1.31 | 2.72 / 1.59 = 1.71 | 3.30 / 2.73 = 1.21 | 207 |

Command: scripts/candidates.sh, then `scripts/table.py data/candidates cpu ...` and `scripts/more.py data/candidates loom candidate gtk-4.20`. Raw: data/candidates/cpu-*.jsonl.

## 14:40 UTC First answer: main bed25979 against GTK 4.20 and 4.14

Loom / GTK, median of the ratios of one round (least to greatest). 5 rounds in turns, pinned to cores 2 and 3, nothing else running, both sides on llvmpipe of Mesa 25.2.8 (GPUI_RENDERER=wgpu for LoomDesktop). "Met" = at or below GTK 4.20.

### Main, met or not met
| scene | condition | ratio | |
|---|---|---|---|
| media-grid-zoom | main thread, median | 5.14 (5.06 to 5.58) | not met |
| media-grid-zoom | main thread, mean | 4.22 (4.06 to 4.35) | not met |
| media-grid-zoom | main thread, p95 | 3.71 (3.34 to 3.97) | not met |
| media-grid-zoom | main thread, p99 | 1.91 (1.72 to 1.94) | not met |
| media-grid-zoom | all threads but the driver's, mean | 4.49 (4.16 to 4.62) | not met |
| media-grid-zoom | all threads, mean | 1.15 (1.13 to 1.18) | not met |
| media-grid-zoom | all threads, p99 | 1.09 (0.96 to 1.19) | not met |
| media-grid-zoom | peak memory | 0.86 (0.86 to 0.87) | met |
| media-grid-fling | main thread, median | 2.80 (2.61 to 2.92) | not met |
| media-grid-fling | main thread, mean | 1.97 (1.94 to 2.08) | not met |
| media-grid-fling | main thread, p95 | 1.87 (1.75 to 1.96) | not met |
| media-grid-fling | main thread, p99 | 0.22 (0.19 to 0.27) | met |
| media-grid-fling | all threads but the driver's, mean | 2.66 (2.63 to 2.80) | not met |
| media-grid-fling | all threads, mean | 0.25 (0.25 to 0.26) | met |
| media-grid-fling | all threads, p99 | 0.20 (0.18 to 0.26) | met |
| media-grid-fling | peak memory | 0.76 (0.75 to 0.76) | met |
| search-typing | main thread, median | 1.90 (1.85 to 1.99) | not met |
| search-typing | main thread, mean | 1.43 (1.39 to 1.48) | not met |
| search-typing | main thread, p95 | 2.15 (1.90 to 2.21) | not met |
| search-typing | main thread, p99 | 0.51 (0.49 to 0.53) | met |
| search-typing | all threads but the driver's, mean | 1.43 (1.39 to 1.48) | not met |
| search-typing | all threads, mean | 0.91 (0.89 to 0.96) | met |
| search-typing | all threads, p99 | 0.66 (0.64 to 0.70) | met |
| search-typing | peak memory | 0.85 (0.85 to 0.86) | met |

Not met, largest ratio first: media-grid-zoom main thread, median 5.14, media-grid-zoom all threads but the driver's, mean 4.49, media-grid-zoom main thread, mean 4.22, media-grid-zoom main thread, p95 3.71, media-grid-fling main thread, median 2.80, media-grid-fling all threads but the driver's, mean 2.66, search-typing main thread, p95 2.15, media-grid-fling main thread, mean 1.97, media-grid-zoom main thread, p99 1.91, search-typing main thread, median 1.90, media-grid-fling main thread, p95 1.87, search-typing all threads but the driver's, mean 1.43, search-typing main thread, mean 1.43, media-grid-zoom all threads, mean 1.15, media-grid-zoom all threads, p99 1.09.

### All values
Times are ms of processor time per scripted step, 240 steps. "loom-again" is the same package a second time, that is the noise.

| scene | value | loom | loom-again | loom / loom-again | gtk-4.20 | loom / gtk-4.20 | gtk-4.14 | loom / gtk-4.14 |
|---|---|---|---|---|---|---|---|---|
| media-grid-fling | main thread, median | 2.22 | 2.19 | 1.00 (0.97 to 1.04) | 0.80 | 2.80 (2.61 to 2.92) | 0.75 | 2.92 (2.73 to 3.10) |
| media-grid-fling | main thread, mean | 2.53 | 2.48 | 1.00 (0.97 to 1.06) | 1.28 | 1.97 (1.94 to 2.08) | 5.79 | 0.42 (0.41 to 0.45) |
| media-grid-fling | main thread, p95 | 3.94 | 3.82 | 1.03 (1.00 to 1.07) | 2.09 | 1.87 (1.75 to 1.96) | 64.62 | 0.06 (0.06 to 0.06) |
| media-grid-fling | main thread, p99 | 4.61 | 4.14 | 1.05 (0.86 to 1.36) | 20.79 | 0.22 (0.19 to 0.27) | 85.43 | 0.05 (0.05 to 0.07) |
| media-grid-fling | all threads but the driver's, mean | 4.83 | 4.71 | 1.00 (0.96 to 1.05) | 1.80 | 2.66 (2.63 to 2.80) | 6.31 | 0.75 (0.74 to 0.80) |
| media-grid-fling | all threads, mean | 32.60 | 32.13 | 1.00 (0.98 to 1.04) | 131.06 | 0.25 (0.25 to 0.26) | 156.62 | 0.20 (0.20 to 0.21) |
| media-grid-fling | all threads, p99 | 87.20 | 84.99 | 1.01 (0.85 to 1.13) | 483.44 | 0.20 (0.18 to 0.26) | 502.60 | 0.17 (0.13 to 0.19) |
| media-grid-fling | threads of the driver, mean | 27.77 | 27.41 | 1.00 (0.98 to 1.04) | 129.27 | 0.21 (0.21 to 0.22) | 150.31 | 0.18 (0.18 to 0.19) |
| media-grid-fling | peak memory, MB | 284.09 | 284.10 | 1.00 (1.00 to 1.00) | 376.21 | 0.76 (0.75 to 0.76) | 381.85 | 0.74 (0.74 to 0.74) |
| media-grid-fling | main thread, median, moving steps | 2.22 | 2.19 | 0.99 (0.97 to 1.04) | 0.80 | 2.80 (2.61 to 2.92) | 0.75 | 2.92 (2.73 to 3.10) |
| media-grid-fling | main thread, mean, moving steps | 2.53 | 2.48 | 1.00 (0.97 to 1.06) | 1.28 | 1.97 (1.94 to 2.08) | 5.79 | 0.42 (0.41 to 0.45) |
| media-grid-fling | main thread, p99, moving steps | 4.61 | 4.14 | 1.05 (0.86 to 1.36) | 20.80 | 0.22 (0.19 to 0.27) | 85.43 | 0.05 (0.05 to 0.07) |
| media-grid-zoom | main thread, median | 3.91 | 4.12 | 0.98 (0.90 to 1.01) | 0.72 | 5.14 (5.06 to 5.58) | 0.88 | 4.74 (4.24 to 5.01) |
| media-grid-zoom | main thread, mean | 4.03 | 4.26 | 0.97 (0.90 to 1.01) | 0.93 | 4.22 (4.06 to 4.35) | 2.95 | 1.43 (1.35 to 1.45) |
| media-grid-zoom | main thread, p95 | 6.15 | 6.76 | 0.96 (0.84 to 1.05) | 1.67 | 3.71 (3.34 to 3.97) | 20.73 | 0.29 (0.27 to 0.34) |
| media-grid-zoom | main thread, p99 | 10.63 | 11.18 | 0.96 (0.93 to 1.01) | 5.55 | 1.91 (1.72 to 1.94) | 37.52 | 0.29 (0.28 to 0.30) |
| media-grid-zoom | all threads but the driver's, mean | 7.59 | 7.72 | 0.98 (0.92 to 1.05) | 1.64 | 4.49 (4.16 to 4.62) | 3.72 | 2.12 (2.00 to 2.16) |
| media-grid-zoom | all threads, mean | 60.50 | 62.09 | 0.98 (0.92 to 1.02) | 51.95 | 1.15 (1.13 to 1.18) | 63.33 | 0.97 (0.93 to 1.00) |
| media-grid-zoom | all threads, p99 | 99.68 | 97.99 | 0.97 (0.92 to 1.07) | 85.56 | 1.09 (0.96 to 1.19) | 119.09 | 0.85 (0.80 to 0.92) |
| media-grid-zoom | threads of the driver, mean | 52.90 | 54.37 | 0.98 (0.92 to 1.02) | 50.31 | 1.04 (1.03 to 1.06) | 59.56 | 0.90 (0.86 to 0.93) |
| media-grid-zoom | peak memory, MB | 332.93 | 332.46 | 1.00 (0.99 to 1.01) | 386.67 | 0.86 (0.86 to 0.87) | 378.02 | 0.88 (0.88 to 0.88) |
| media-grid-zoom | main thread, median, moving steps | 3.91 | 4.14 | 0.98 (0.90 to 1.01) | 0.72 | 5.12 (5.07 to 5.57) | 0.88 | 4.71 (4.21 to 4.99) |
| media-grid-zoom | main thread, mean, moving steps | 4.06 | 4.30 | 0.97 (0.90 to 1.01) | 0.93 | 4.23 (4.06 to 4.36) | 2.97 | 1.43 (1.35 to 1.45) |
| media-grid-zoom | main thread, p99, moving steps | 10.63 | 11.18 | 0.96 (0.93 to 1.01) | 5.55 | 1.91 (1.72 to 1.94) | 37.52 | 0.29 (0.28 to 0.30) |
| search-typing | main thread, median | 2.94 | 2.89 | 1.02 (0.95 to 1.09) | 1.55 | 1.90 (1.85 to 1.99) | 1.75 | 1.73 (1.57 to 1.85) |
| search-typing | main thread, mean | 3.58 | 3.55 | 1.02 (0.94 to 1.07) | 2.50 | 1.43 (1.39 to 1.48) | 18.69 | 0.20 (0.18 to 0.20) |
| search-typing | main thread, p95 | 8.86 | 8.86 | 1.01 (0.79 to 1.16) | 4.06 | 2.15 (1.90 to 2.21) | 112.57 | 0.08 (0.07 to 0.09) |
| search-typing | main thread, p99 | 12.79 | 12.33 | 1.02 (0.84 to 1.14) | 25.08 | 0.51 (0.49 to 0.53) | 121.85 | 0.11 (0.09 to 0.11) |
| search-typing | all threads but the driver's, mean | 3.58 | 3.55 | 1.02 (0.94 to 1.07) | 2.50 | 1.43 (1.39 to 1.48) | 18.69 | 0.20 (0.18 to 0.20) |
| search-typing | all threads, mean | 11.27 | 10.98 | 1.02 (0.95 to 1.09) | 12.35 | 0.91 (0.89 to 0.96) | 30.42 | 0.38 (0.35 to 0.39) |
| search-typing | all threads, p99 | 26.49 | 25.65 | 1.04 (0.94 to 1.09) | 40.84 | 0.66 (0.64 to 0.70) | 145.13 | 0.18 (0.16 to 0.20) |
| search-typing | threads of the driver, mean | 7.68 | 7.46 | 1.02 (0.95 to 1.10) | 9.85 | 0.78 (0.76 to 0.82) | 11.74 | 0.66 (0.61 to 0.70) |
| search-typing | peak memory, MB | 209.67 | 209.55 | 1.00 (0.99 to 1.01) | 245.59 | 0.85 (0.85 to 0.86) | 264.70 | 0.79 (0.79 to 0.80) |
| search-typing | main thread, median, moving steps | 2.94 | 2.89 | 1.02 (0.95 to 1.09) | 1.55 | 1.90 (1.85 to 1.99) | 1.75 | 1.73 (1.57 to 1.85) |
| search-typing | main thread, mean, moving steps | 3.58 | 3.55 | 1.02 (0.94 to 1.07) | 2.50 | 1.43 (1.39 to 1.48) | 18.69 | 0.20 (0.18 to 0.20) |
| search-typing | main thread, p99, moving steps | 12.79 | 12.33 | 1.02 (0.84 to 1.14) | 25.08 | 0.51 (0.49 to 0.53) | 121.85 | 0.11 (0.09 to 0.11) |

- All 240 steps count in "met or not met". The rows "moving steps" leave out steps in which the picture of LoomDesktop stays (2 in the zoom, none in the other two, `turns.py moving`).
- "All threads but the driver's" still holds the worker that scales the photos of the bench, on both sides. Column "photos" of the raw data has it alone.
- GTK 4.14 has a high p95 and p99 in all scenes because it builds Vulkan pipelines anew (README of the folder, not checked again here). GTK 4.20 is the one that counts.
- The blur behind the bar makes GTK draw the grid twice, so "all threads" of media-grid-fling is mostly a comparison of two ways to blur on a software driver.
- Against the comparison of 24 December (zoom mean 3.08, fling 1.84, search 1.08 on another machine) every ratio of the mean is higher here. The cause was not looked for.
- "Peak memory" is the high mark of the resident memory of the whole process, start included.

Command: `. scripts/sides.sh; python3 scripts/rounds.py cpu data/main media-grid-zoom,media-grid-fling,search-typing 5 2,3 "${MAIN[@]}" "$GTK420" "$GTK414"`, then `scripts/verdict.py data/main loom gtk-4.20` and `scripts/table.py data/main cpu --moving data/moving loom loom-again gtk-4.20 gtk-4.14`. Raw: data/main/cpu-*.jsonl.

## 14:00 UTC The GTK program runs with both versions
GTK 4.20.1 and 4.14.5 play all 240 steps of media-grid-zoom, media-grid-fling and search-typing with GSK_RENDERER=vulkan on llvmpipe, exit code 0, the photos appear, looked at one picture per scene and version. No times yet: the package of main is still being built on the same machine.

## 2. The GTK program, read before it was trusted (step 2, only read)
Files of origin/native-linux-final 2de1abd5: Gtk = Benchmarks/NativeBaseline/Gtk4/src, scenes = Benchmarks/LoomLayoutBench/Scenes of main bed25979 (kit = Scenarios/kit.loom). "Less" makes GTK look cheaper than the same scene would be, "more" dearer.

All scenes
- Less: it is ONE custom widget that builds render nodes by hand (Stage.cpp:56-79), no GtkListView or GtkGridView, no widget per tile, no CSS and no GTK layout. An ordinary GTK app does more per frame. So "at or below" here means at or below hand written GSK code.
- Less: the script calls the scene directly (Stage.cpp:34-37), no GDK input event and no hit test. The wheel moves the offset at once (ZoomGrid.cpp:20, MediaGrid.cpp:56-63, SearchList.cpp:70-77).
- Less: GTK_A11Y=none in the measurement (turns.py:75, rounds.py here).
- Same: a frame is only drawn when something moves (Stage.cpp:39). GTK's clock runs at 60 Hz without a compositor, the script still moves 1/120 s per frame. This changes the elapsed time, not the script.
- Same: photos are scaled on one worker thread and handed over on the main thread (Pictures.cpp:51-79).

media-grid-zoom
- Less: under a photo the coloured square is left out (ZoomGrid.cpp:139-143). The scene draws both (kit:67-72).
- Less: only the tiles in the window exist (ZoomGrid.cpp:110), nothing is laid out or kept ahead. Which tiles would have been built is only an index range (load, 96-101).
- Less: a duration badge is one texture that is drawn once per text (Drawing.cpp:83-112, ZoomGrid.cpp:124, 144-150). The scene has a rounded box, a symbol and a text per tile (kit:311). The symbol is a plain box in GTK (Drawing.cpp:99-101), while main has a real shape for play.fill (Devkit/gpui/symbols/names.tsv:16).
- More: every visible tile gets new nodes in every drawn frame, also when it only scrolls (ZoomGrid.cpp:126-154).
- Differs: tiles stand on whole pixels in flight (ZoomGrid.cpp:129).

media-grid-fling
- Less: the marks of picked tiles come and go at once (MediaGrid.cpp:110-114). The scene fades them (kit:312-316 `.transition(.fade)`, animation 0.15 in MediaScenarios.swift:13), every sixth step picks other tiles.
- Less: "N selected" is a crossfade of two texts (Drawing.cpp:114-131). The scene asks for textMorph (media-grid-fling.loom:13), which moves single letters.
- Less: no coloured square under a photo (MediaGrid.cpp:98-104), badge as one texture (106-108).
- More: every pick builds the nodes of ALL visible rows again (MediaGrid.cpp:51, 84-118), not only of the changed tiles.
- More: the grid is drawn a second time as the source of the blur behind the bar (MediaGrid.cpp:163-166, 187). This lands mostly on the driver threads.

search-typing
- Less: the lower case texts are made once at the start (SearchList.cpp:53-54). The scene writes lower(...) in every filter (search-typing.loom:5, 14-15), if the engine keeps the results was not checked.
- Less: rows that are not visible get an estimated height (SearchList.cpp:122-127), only visible rows are shaped (146-164, 284-300).
- Less: while nothing in the list changes its node is used again as a whole (SearchList.cpp:314).
- Less: the people strip is not a scroll view (SearchList.cpp:241-246).
- More: people slide to their new places in 0.2 s (SearchList.cpp:191-194, 207). The scene puts them there at once (README of the folder).
- More: a row that left the window loses its shaped text (SearchList.cpp:300) and is shaped again when it returns.

Missing: chat-fling-live and sticker-grid-fling. Scenes.cpp opens media-grid-zoom, media-grid-fling and search-typing only.
Sum: more places with less work than with more. GTK is a favourable, therefore strict, yardstick.
