# KEY qt: LoomDesktop of today's main against the Qt programs

Main: TelegramMessenger/Loom bed2597945bfa048617b45770abc6ebe97177810. Qt programs, exporter and frame meter: origin/native-linux-final 2de1abd5b6acb87984655c634585b33ec9d82552, folder Benchmarks/NativeBaseline. Build: scripts/setup.md.
Third side: origin/check-carry-1 3d4908ee, which stands on main 82acdb12, 18 commits before the main measured here.

## 14:01 UTC Result
**Two ways to draw.** Without a GPU LoomDesktop now takes GPUI's own processor renderer, Qt takes llvmpipe. "Same driver" sets GPUI_RENDERER=wgpu, so both programs use lavapipe. "As shipped" sets nothing. As shipped compares two rasterisers and says little about a machine with a GPU, so "same driver" is the comparison for #1384.

**Against the goal** (frame time, p99, main-thread processor time and peak memory at or below native), same driver: none of the three scenes meets all four. Peak memory is met in all. Frame time is met in media-grid-fling only (0.76), search-typing is just above (1.11, second series 1.07), media-grid-zoom is not met (1.33, second series 1.19). Mean main-thread time is not met anywhere, but Qt draws on a render thread. With Qt's basic render loop, where all of Qt runs on the main thread, the mean instruction ratio is 2.91 in zoom, 2.14 in fling and 0.95 in search.

### Same driver, Loom / Qt
| scene | time, all threads | p95 | p99 | without driver | main thread | main p95 | main p99 | peak memory | settled memory |
|---|---|---|---|---|---|---|---|---|---|
| media-grid-zoom | 1.33 NOT met | 1.25 NOT met | 1.34 NOT met | 2.81 NOT met | 27.70 NOT met | 16.08 NOT met | 11.08 NOT met | 0.88 met | 0.88 met |
| media-grid-fling | 0.76 met | 0.99~ met | 0.99~ met | 1.77 NOT met | 4.36 NOT met | 2.41 NOT met | 1.89 NOT met | 0.89 met | 0.86 met |
| search-typing | 1.11~ NOT met | 0.93 met | 0.91 met | 1.15 NOT met | 1.93 NOT met | 0.72 met | 0.83 met | 0.91 met | 0.96 met |
| chat-fling-live | 0.65 met | 1.06~ NOT met | 1.07~ NOT met | 1.15 NOT met | 3.43 NOT met | 1.65 NOT met | 1.21 NOT met | 0.67 met | 0.62 met |
| sticker-grid-fling | 1.49 NOT met | 1.49 NOT met | 1.35 NOT met | 3.77 NOT met | 9.38 NOT met | 6.36 NOT met | 4.75 NOT met | 0.82 met | 0.89 met |

Not met, largest first:

- 27.70 media-grid-zoom, main thread (24.46 to 29.64)
- 16.08 media-grid-zoom, main p95 (13.72 to 18.83)
- 11.08 media-grid-zoom, main p99 (10.53 to 12.92)
- 9.38 sticker-grid-fling, main thread (7.98 to 10.49)
- 6.36 sticker-grid-fling, main p95 (5.40 to 6.95)
- 4.75 sticker-grid-fling, main p99 (4.41 to 6.18)
- 4.36 media-grid-fling, main thread (4.06 to 4.50)
- 3.77 sticker-grid-fling, without driver (3.28 to 4.21)
- 3.43 chat-fling-live, main thread (3.11 to 3.73)
- 2.81 media-grid-zoom, without driver (2.64 to 3.06)
- 2.41 media-grid-fling, main p95 (2.35 to 2.54)
- 1.93 search-typing, main thread (1.77 to 2.04)
- 1.89 media-grid-fling, main p99 (1.57 to 1.92)
- 1.77 media-grid-fling, without driver (1.69 to 1.79)
- 1.65 chat-fling-live, main p95 (1.55 to 1.74)
- 1.49 sticker-grid-fling, time, all threads (1.34 to 1.59)
- 1.49 sticker-grid-fling, p95 (1.22 to 1.63)
- 1.35 sticker-grid-fling, p99 (1.22 to 1.56)
- 1.34 media-grid-zoom, p99 (1.19 to 1.49)
- 1.33 media-grid-zoom, time, all threads (1.26 to 1.42)
- 1.25 media-grid-zoom, p95 (1.22 to 1.47)
- 1.21 chat-fling-live, main p99 (1.16 to 1.43)
- 1.15 chat-fling-live, without driver (1.06 to 1.24)
- 1.15 search-typing, without driver (1.04 to 1.18)
- 1.11 search-typing, time, all threads (0.99 to 1.11)
- 1.07 chat-fling-live, p99 (0.92 to 1.17)
- 1.06 chat-fling-live, p95 (0.83 to 1.12)

"~": the five rounds lie on both sides of 1.00. All 240 steps count. p95 and p99 without "main" are processor time of all threads in one step. "Without driver" leaves out the threads of the Vulkan driver.

### As shipped, Loom / Qt
| scene | time, all threads | p95 | p99 | without driver | main thread | main p95 | main p99 | peak memory | settled memory |
|---|---|---|---|---|---|---|---|---|---|
| media-grid-zoom | 0.45 met | 0.61 met | 0.60 met | 6.94 NOT met | 106.62 NOT met | 54.20 NOT met | 25.84 NOT met | 0.65 met | 0.62 met |
| media-grid-fling | 0.14 met | 0.24 met | 0.28 met | 2.13 NOT met | 6.34 NOT met | 5.75 NOT met | 4.49 NOT met | 0.65 met | 0.66 met |
| search-typing | 0.33 met | 0.40 met | 0.50 met | 1.19 NOT met | 2.00 NOT met | 0.81 met | 0.89~ met | 0.59 met | 0.52 met |
| chat-fling-live | 0.10 met | 0.18 met | 0.27 met | 1.34 NOT met | 3.99 NOT met | 2.33 NOT met | 1.70 NOT met | 0.49 met | 0.44 met |
| sticker-grid-fling | 0.75 met | 0.73 met | 0.71 met | 8.01 NOT met | 19.87 NOT met | 12.22 NOT met | 10.34 NOT met | 0.62 met | 0.60 met |

"Without driver" is no fair column here: the rasteriser of Loom is inside it, the one of Qt is not.

### Scatter and values, same driver
| scene | value | loom | loom-again | loom / loom-again | qt | loom / qt |
|---|---|---|---|---|---|---|
| chat-fling-live | process | 15.52 | 16.09 | 0.97 (0.94 to 1.01) | 23.26 | 0.65 (0.59 to 0.68) |
| chat-fling-live | process95 | 29.30 | 30.21 | 0.96 (0.93 to 1.00) | 26.61 | 1.06 (0.83 to 1.12) |
| chat-fling-live | process99 | 36.07 | 37.76 | 0.94 (0.82 to 1.01) | 34.02 | 1.07 (0.92 to 1.17) |
| chat-fling-live | main | 2.13 | 2.11 | 0.98 (0.90 to 1.03) | 0.59 | 3.43 (3.11 to 3.73) |
| chat-fling-live | main95 | 3.49 | 3.67 | 0.95 (0.86 to 1.06) | 2.08 | 1.65 (1.55 to 1.74) |
| chat-fling-live | main99 | 5.32 | 5.57 | 0.98 (0.74 to 1.05) | 4.08 | 1.21 (1.16 to 1.43) |
| chat-fling-live | own | 2.22 | 2.20 | 0.98 (0.90 to 1.03) | 1.82 | 1.15 (1.06 to 1.24) |
| chat-fling-live | driver | 13.25 | 13.76 | 0.96 (0.94 to 1.01) | 21.43 | 0.61 (0.55 to 0.63) |
| media-grid-fling | process | 23.01 | 22.40 | 1.01 (0.93 to 1.07) | 31.61 | 0.76 (0.68 to 0.78) |
| media-grid-fling | process95 | 62.30 | 60.43 | 0.99 (0.96 to 1.08) | 61.81 | 0.99 (0.97 to 1.07) |
| media-grid-fling | process99 | 65.32 | 62.60 | 1.03 (0.94 to 1.06) | 65.82 | 0.99 (0.84 to 1.02) |
| media-grid-fling | main | 1.55 | 1.50 | 1.00 (0.90 to 1.13) | 0.38 | 4.36 (4.06 to 4.50) |
| media-grid-fling | main95 | 3.01 | 2.87 | 1.01 (0.91 to 1.13) | 1.20 | 2.41 (2.35 to 2.54) |
| media-grid-fling | main99 | 3.44 | 3.10 | 1.02 (0.95 to 1.15) | 1.88 | 1.89 (1.57 to 1.92) |
| media-grid-fling | own | 3.52 | 3.46 | 1.00 (0.91 to 1.07) | 2.08 | 1.77 (1.69 to 1.79) |
| media-grid-fling | driver | 19.49 | 18.95 | 1.01 (0.94 to 1.07) | 29.51 | 0.69 (0.61 to 0.71) |
| media-grid-zoom | process | 45.26 | 44.74 | 0.97 (0.92 to 1.08) | 33.47 | 1.33 (1.26 to 1.42) |
| media-grid-zoom | process95 | 62.90 | 61.29 | 0.98 (0.91 to 1.19) | 46.07 | 1.25 (1.22 to 1.47) |
| media-grid-zoom | process99 | 75.08 | 75.21 | 1.01 (0.94 to 1.08) | 55.84 | 1.34 (1.19 to 1.49) |
| media-grid-zoom | main | 3.10 | 3.12 | 0.94 (0.88 to 1.10) | 0.11 | 27.70 (24.46 to 29.64) |
| media-grid-zoom | main95 | 4.77 | 5.13 | 0.93 (0.85 to 1.22) | 0.32 | 16.08 (13.72 to 18.83) |
| media-grid-zoom | main99 | 8.99 | 9.27 | 0.97 (0.92 to 1.00) | 0.79 | 11.08 (10.53 to 12.92) |
| media-grid-zoom | own | 6.22 | 6.19 | 0.97 (0.91 to 1.10) | 2.18 | 2.81 (2.64 to 3.06) |
| media-grid-zoom | driver | 39.04 | 38.56 | 0.97 (0.93 to 1.08) | 31.28 | 1.23 (1.17 to 1.31) |
| search-typing | process | 7.78 | 7.79 | 0.98 (0.97 to 1.03) | 7.52 | 1.11 (0.99 to 1.11) |
| search-typing | process95 | 16.51 | 16.56 | 1.01 (0.97 to 1.01) | 18.41 | 0.93 (0.87 to 0.95) |
| search-typing | process99 | 19.07 | 19.66 | 0.99 (0.93 to 1.05) | 22.00 | 0.91 (0.81 to 0.96) |
| search-typing | main | 2.27 | 2.27 | 0.99 (0.95 to 1.03) | 1.20 | 1.93 (1.77 to 2.04) |
| search-typing | main95 | 6.33 | 6.38 | 0.98 (0.96 to 1.09) | 8.76 | 0.72 (0.66 to 0.79) |
| search-typing | main99 | 9.80 | 9.55 | 0.97 (0.90 to 1.07) | 11.74 | 0.83 (0.78 to 0.88) |
| search-typing | own | 2.27 | 2.28 | 0.99 (0.95 to 1.03) | 2.07 | 1.15 (1.04 to 1.18) |
| search-typing | driver | 5.52 | 5.51 | 0.98 (0.97 to 1.03) | 5.45 | 1.08 (0.97 to 1.09) |
| sticker-grid-fling | process | 7.55 | 7.37 | 0.99 (0.83 to 1.14) | 5.05 | 1.49 (1.34 to 1.59) |
| sticker-grid-fling | process95 | 13.53 | 13.09 | 0.99 (0.79 to 1.17) | 9.09 | 1.49 (1.22 to 1.63) |
| sticker-grid-fling | process99 | 14.71 | 13.86 | 1.02 (0.70 to 1.20) | 11.06 | 1.35 (1.22 to 1.56) |
| sticker-grid-fling | main | 1.74 | 1.67 | 0.99 (0.81 to 1.19) | 0.18 | 9.38 (7.98 to 10.49) |
| sticker-grid-fling | main95 | 3.50 | 3.27 | 1.03 (0.73 to 1.19) | 0.55 | 6.36 (5.40 to 6.95) |
| sticker-grid-fling | main99 | 3.73 | 3.56 | 1.02 (0.71 to 1.20) | 0.79 | 4.75 (4.41 to 6.18) |
| sticker-grid-fling | own | 1.74 | 1.67 | 0.99 (0.81 to 1.19) | 0.46 | 3.77 (3.28 to 4.21) |
| sticker-grid-fling | driver | 5.81 | 5.70 | 0.99 (0.84 to 1.13) | 4.60 | 1.27 (1.14 to 1.33) |

### Scatter and values, as shipped
| scene | value | loom-shipped | loom-shipped-again | loom-shipped / loom-shipped-again | qt | loom-shipped / qt |
|---|---|---|---|---|---|---|
| chat-fling-live | process | 2.44 | 2.48 | 0.98 (0.96 to 1.13) | 23.26 | 0.10 (0.10 to 0.11) |
| chat-fling-live | process95 | 5.04 | 4.99 | 1.01 (0.94 to 1.16) | 26.61 | 0.18 (0.15 to 0.19) |
| chat-fling-live | process99 | 9.69 | 9.00 | 1.06 (0.95 to 1.24) | 34.02 | 0.27 (0.25 to 0.36) |
| chat-fling-live | main | 2.34 | 2.39 | 0.98 (0.97 to 1.12) | 0.59 | 3.99 (3.76 to 4.34) |
| chat-fling-live | main95 | 4.81 | 4.50 | 1.09 (0.95 to 1.17) | 2.08 | 2.33 (2.06 to 2.47) |
| chat-fling-live | main99 | 6.53 | 6.57 | 1.05 (0.90 to 1.28) | 4.08 | 1.70 (1.48 to 1.81) |
| chat-fling-live | own | 2.44 | 2.48 | 0.98 (0.96 to 1.13) | 1.82 | 1.34 (1.26 to 1.43) |
| chat-fling-live | driver | 0.00 | 0.00 | nan (nan to nan) | 21.43 | 0.00 (0.00 to 0.00) |
| media-grid-fling | process | 4.24 | 4.14 | 1.03 (0.99 to 1.08) | 31.61 | 0.14 (0.13 to 0.15) |
| media-grid-fling | process95 | 14.79 | 14.43 | 1.02 (1.00 to 1.03) | 61.81 | 0.24 (0.23 to 0.26) |
| media-grid-fling | process99 | 18.36 | 18.02 | 1.01 (0.98 to 1.06) | 65.82 | 0.28 (0.23 to 0.32) |
| media-grid-fling | main | 2.33 | 2.28 | 1.02 (0.98 to 1.07) | 0.38 | 6.34 (6.00 to 6.75) |
| media-grid-fling | main95 | 6.86 | 6.53 | 1.03 (1.01 to 1.06) | 1.20 | 5.75 (5.09 to 5.93) |
| media-grid-fling | main99 | 8.55 | 8.25 | 1.06 (0.96 to 1.10) | 1.88 | 4.49 (4.39 to 4.75) |
| media-grid-fling | own | 4.24 | 4.14 | 1.03 (0.99 to 1.08) | 2.08 | 2.13 (2.02 to 2.21) |
| media-grid-fling | driver | 0.00 | 0.00 | nan (nan to nan) | 29.51 | 0.00 (0.00 to 0.00) |
| media-grid-zoom | process | 15.54 | 14.98 | 1.00 (0.95 to 1.04) | 33.47 | 0.45 (0.44 to 0.49) |
| media-grid-zoom | process95 | 29.70 | 29.34 | 0.95 (0.94 to 1.06) | 46.07 | 0.61 (0.56 to 0.65) |
| media-grid-zoom | process99 | 33.88 | 34.62 | 0.99 (0.81 to 1.03) | 55.84 | 0.60 (0.48 to 0.65) |
| media-grid-zoom | main | 12.55 | 11.98 | 1.01 (0.94 to 1.05) | 0.11 | 106.62 (104.19 to 118.26) |
| media-grid-zoom | main95 | 17.95 | 16.93 | 1.00 (0.91 to 1.06) | 0.32 | 54.20 (50.72 to 68.04) |
| media-grid-zoom | main99 | 20.43 | 19.61 | 1.04 (0.92 to 1.05) | 0.79 | 25.84 (22.73 to 28.96) |
| media-grid-zoom | own | 15.54 | 14.98 | 1.00 (0.95 to 1.04) | 2.18 | 6.94 (6.82 to 7.35) |
| media-grid-zoom | driver | 0.00 | 0.00 | nan (nan to nan) | 31.28 | 0.00 (0.00 to 0.00) |
| search-typing | process | 2.44 | 2.44 | 0.99 (0.95 to 1.00) | 7.52 | 0.33 (0.31 to 0.35) |
| search-typing | process95 | 7.36 | 7.72 | 0.95 (0.92 to 0.99) | 18.41 | 0.40 (0.40 to 0.43) |
| search-typing | process99 | 10.64 | 11.83 | 0.95 (0.90 to 1.03) | 22.00 | 0.50 (0.48 to 0.54) |
| search-typing | main | 2.44 | 2.44 | 0.99 (0.95 to 1.00) | 1.20 | 2.00 (1.91 to 2.19) |
| search-typing | main95 | 7.34 | 7.70 | 0.95 (0.92 to 0.99) | 8.76 | 0.81 (0.79 to 0.91) |
| search-typing | main99 | 10.59 | 11.64 | 0.95 (0.90 to 1.03) | 11.74 | 0.89 (0.84 to 1.04) |
| search-typing | own | 2.44 | 2.44 | 0.99 (0.95 to 1.00) | 2.07 | 1.19 (1.12 to 1.27) |
| search-typing | driver | 0.00 | 0.00 | nan (nan to nan) | 5.45 | 0.00 (0.00 to 0.00) |
| sticker-grid-fling | process | 3.90 | 3.73 | 1.00 (0.95 to 1.12) | 5.05 | 0.75 (0.70 to 0.82) |
| sticker-grid-fling | process95 | 7.12 | 6.85 | 1.00 (0.94 to 1.22) | 9.09 | 0.73 (0.71 to 0.89) |
| sticker-grid-fling | process99 | 7.50 | 7.64 | 1.05 (0.91 to 1.16) | 11.06 | 0.71 (0.67 to 0.80) |
| sticker-grid-fling | main | 3.90 | 3.72 | 1.00 (0.95 to 1.12) | 0.18 | 19.87 (19.52 to 22.43) |
| sticker-grid-fling | main95 | 7.12 | 6.85 | 1.00 (0.94 to 1.22) | 0.55 | 12.22 (11.94 to 14.72) |
| sticker-grid-fling | main99 | 7.50 | 7.64 | 1.05 (0.91 to 1.16) | 0.79 | 10.34 (8.56 to 12.85) |
| sticker-grid-fling | own | 3.90 | 3.73 | 1.00 (0.95 to 1.12) | 0.46 | 8.01 (7.83 to 8.89) |
| sticker-grid-fling | driver | 0.00 | 0.00 | nan (nan to nan) | 4.60 | 0.00 (0.00 to 0.00) |

### Memory, MB
hwm = peak resident memory of the script from the 3 memory runs, peakPss and settledPss = highest PSS during the script and during about 600 frames after it, read every 50 ms. Two runs went side by side on two displays while callgrind and a compiler ran, so PSS (which splits shared pages) is less exact than hwm. The peak column of the verdict is hwm of the 5 timed rounds.
| scene | value | loom | loom-again | loom / loom-again | loom-shipped | loom / loom-shipped | qt | loom / qt |
|---|---|---|---|---|---|---|---|---|
| chat-fling-live | hwm | 249.86 | 249.18 | 1.00 (1.00 to 1.01) | 182.84 | 1.36 (1.36 to 1.37) | 379.08 | 0.66 (0.65 to 0.66) |
| chat-fling-live | peakPss | 195.76 | 165.73 | 1.16 (1.00 to 1.18) | 125.55 | 1.53 (1.41 to 1.72) | 317.50 | 0.62 (0.60 to 0.65) |
| chat-fling-live | settledPss | 198.62 | 194.44 | 1.01 (1.00 to 1.02) | 138.50 | 1.43 (1.41 to 1.48) | 311.94 | 0.62 (0.54 to 0.64) |
| media-grid-fling | hwm | 283.70 | 283.92 | 1.00 (1.00 to 1.00) | 204.70 | 1.39 (1.38 to 1.41) | 317.30 | 0.89 (0.89 to 0.89) |
| media-grid-fling | peakPss | 231.42 | 228.99 | 0.98 (0.89 to 1.15) | 135.17 | 1.50 (1.48 to 1.72) | 244.91 | 0.89 (0.83 to 0.94) |
| media-grid-fling | settledPss | 205.62 | 204.31 | 0.99 (0.99 to 1.02) | 161.59 | 1.29 (1.25 to 1.48) | 245.54 | 0.86 (0.82 to 0.89) |
| media-grid-zoom | hwm | 337.70 | 336.48 | 1.00 (0.98 to 1.03) | 247.01 | 1.37 (1.34 to 1.39) | 383.21 | 0.88 (0.87 to 0.88) |
| media-grid-zoom | peakPss | 261.95 | 281.70 | 0.99 (0.93 to 1.02) | 177.04 | 1.48 (1.43 to 1.63) | 311.69 | 0.85 (0.82 to 0.89) |
| media-grid-zoom | settledPss | 280.15 | 280.25 | 1.01 (0.99 to 1.05) | 201.77 | 1.43 (1.39 to 1.55) | 319.10 | 0.88 (0.86 to 0.90) |
| search-typing | hwm | 210.80 | 211.23 | 1.00 (0.95 to 1.00) | 133.85 | 1.57 (1.55 to 1.58) | 235.05 | 0.90 (0.89 to 0.90) |
| search-typing | peakPss | 154.20 | 145.54 | 1.06 (1.01 to 1.10) | 85.57 | 1.81 (1.60 to 2.34) | 159.37 | 0.97 (0.83 to 1.02) |
| search-typing | settledPss | 154.38 | 135.67 | 1.05 (0.98 to 1.21) | 91.17 | 1.69 (1.55 to 2.22) | 160.68 | 0.96 (0.80 to 0.99) |
| sticker-grid-fling | hwm | 255.19 | 255.41 | 1.00 (1.00 to 1.00) | 194.61 | 1.31 (1.31 to 1.31) | 310.64 | 0.82 (0.82 to 0.82) |
| sticker-grid-fling | peakPss | 184.05 | 202.54 | 0.92 (0.87 to 1.00) | 140.08 | 1.31 (1.27 to 1.38) | 236.23 | 0.78 (0.77 to 0.89) |
| sticker-grid-fling | settledPss | 201.32 | 204.20 | 0.99 (0.99 to 1.00) | 129.45 | 1.55 (1.27 to 1.58) | 227.97 | 0.89 (0.88 to 0.94) |

### Frame time as tools/arena reads it, LoomDesktop only
Median of the 3 memory runs (machine not quiet). arena p95 and p99 are layout and paint of one frame on the clock (frameMs of the report). Qt has no such value, so the main-thread columns above stand in for it on both sides.
| scene | side | time, ms | p95 | p99 | peak MB |
|---|---|---|---|---|---|
| chat-fling-live | loom | 14.37 | 2.48 | 8.40 | 249.85 |
| chat-fling-live | loom-shipped | 2.30 | 1.84 | 2.67 | 182.84 |
| media-grid-fling | loom | 23.41 | 7.88 | 18.25 | 283.70 |
| media-grid-fling | loom-shipped | 4.49 | 2.15 | 4.89 | 204.70 |
| media-grid-zoom | loom | 48.76 | 15.56 | 24.24 | 337.70 |
| media-grid-zoom | loom-shipped | 16.54 | 7.00 | 12.58 | 247.01 |
| search-typing | loom | 7.63 | 10.88 | 20.95 | 210.80 |
| search-typing | loom-shipped | 2.54 | 8.80 | 14.60 | 133.85 |
| sticker-grid-fling | loom | 7.49 | 2.55 | 4.00 | 255.19 |
| sticker-grid-fling | loom-shipped | 3.92 | 2.09 | 2.25 | 194.61 |

### Main-thread instructions, M per step, all 240 steps (callgrind)
main-sse and carry-sse: LoomDesktop without the x86-64-v3 library, GPUI_RENDERER=wgpu, LP_NO_RAST=1. qt: threaded render loop, main thread only, the render thread is not in it. qt-basic: QSG_RENDER_LOOP=basic, drawing included.
| scene | side | mean | median | p95 | p99 | max | mean main-sse / side | p99 main-sse / side |
|---|---|---|---|---|---|---|---|---|
| media-grid-zoom | main-sse | 12.65 | 11.97 | 19.82 | 39.85 | 46.50 | | |
| media-grid-zoom | carry-sse | 12.29 | 11.03 | 20.33 | 40.15 | 52.32 | 1.03 | 0.99 |
| media-grid-zoom | qt | 0.09 | 0.03 | 0.25 | 1.41 | 2.27 | 147.48 | 28.20 |
| media-grid-zoom | qt-basic | 4.34 | 2.12 | 15.11 | 42.21 | 48.31 | 2.91 | 0.94 |
| media-grid-fling | main-sse | 5.34 | 4.43 | 8.86 | 10.91 | 14.18 | | |
| media-grid-fling | carry-sse | 17.29 | 16.48 | 21.91 | 23.55 | 24.84 | 0.31 | 0.46 |
| media-grid-fling | qt | 0.44 | 0.04 | 1.59 | 3.72 | 5.16 | 12.16 | 2.93 |
| media-grid-fling | qt-basic | 2.50 | 0.22 | 12.20 | 15.31 | 19.51 | 2.14 | 0.71 |
| search-typing | main-sse | 9.92 | 7.55 | 30.03 | 45.57 | 51.83 | | |
| search-typing | carry-sse | 10.96 | 8.59 | 31.16 | 46.75 | 52.88 | 0.91 | 0.97 |
| search-typing | qt | 8.08 | 0.12 | 72.39 | 88.50 | 92.90 | 1.23 | 0.51 |
| search-typing | qt-basic | 10.43 | 1.49 | 80.35 | 100.42 | 101.53 | 0.95 | 0.45 |
| chat-fling-live | main-sse | 8.23 | 7.48 | 15.61 | 29.30 | 136.69 | | |
| chat-fling-live | carry-sse | 9.07 | 8.34 | 16.46 | 30.16 | 137.38 | 0.91 | 0.97 |
| chat-fling-live | qt | 1.06 | 0.46 | 5.62 | 13.09 | 15.91 | 7.73 | 2.24 |
| chat-fling-live | qt-basic | 3.61 | 2.25 | 13.06 | 29.49 | 33.63 | 2.28 | 0.99 |
| sticker-grid-fling | main-sse | 8.38 | 10.11 | 16.56 | 18.10 | 18.54 | | |
| sticker-grid-fling | carry-sse | 15.37 | 19.17 | 27.46 | 29.08 | 29.84 | 0.54 | 0.62 |
| sticker-grid-fling | qt | 0.25 | 0.06 | 1.21 | 1.52 | 3.77 | 33.72 | 11.89 |
| sticker-grid-fling | qt-basic | 0.59 | 0.56 | 1.80 | 2.21 | 4.72 | 14.09 | 8.20 |

- One run each, so no scatter for these counts. Loom and Qt start photos on other threads, and valgrind changes when they arrive.
- Some Qt runs aborted in the frame meter while the program closed (free in remember(), FrameMeter/meter.cpp), after step 239. All 240 steps are complete.
- In the still part of media-grid-fling Loom takes about 4 M instructions per step, Qt with everything on one thread about 0.2 M. The keystrokes of search-typing are cheaper in Loom (p99 45.6 against 88.5 M).

### check-carry-1 as a third side
It compiles. 5 more rounds in turns, median ratio carry / main (raw: data-carry):
| scene | same driver: time | main thread | as shipped: time | main thread |
|---|---|---|---|---|
| media-grid-zoom | 0.98 | 0.99 | 1.02 | 1.02 |
| media-grid-fling | 1.10 | 2.12 | 1.39 | 1.72 |
| search-typing | 1.02 | 1.08 | 1.07 | 1.07 |
| chat-fling-live | 1.00 | 1.09 | 1.11 | 1.12 |
| sticker-grid-fling | 1.13 | 1.68 | 1.27 | 1.27 |

- carry / Qt, same driver, verdicts:
  | scene | time, all threads | p95 | p99 | without driver | main thread | main p95 | main p99 | peak memory | settled memory |
  |---|---|---|---|---|---|---|---|---|---|
- In media-grid-zoom only 10 of 240 steps are moved without painting under callgrind (3.05 M each, painted ones 12.80 M). The mean falls only from 12.65 to 12.29 M. Why the other steps are painted was not looked into (it belongs to KEY carry).
- The other scenes are dearer than main. The branch lacks 18 commits of main, among them ce0d1e34 (sticky headers, #3546), which names media-grid-fling. So this is no proof that carry costs anything there: that needs main 82acdb12 as a side, which was not built.

## Where the Qt program does less or more
Paths under Benchmarks/NativeBaseline/QtQuick, scenes under Benchmarks/LoomLayoutBench/Scenes/Scenarios. "Seen" = in pictures/, the rest is read in the code. Nothing was changed.

Less:
1. Icons are plain boxes (qml/StandIn.qml:4, used in MediaTile.qml:38 and 75, SearchTyping.qml, Bubble.qml, ChatHeader.qml, Composer.qml). Loom now draws the symbols (kit.loom:311 and 315, search-typing.loom:17). Seen.
2. media-grid-zoom: a duration badge is one texture, painted once per text (src/ZoomGrid.cpp:153 to 172). Loom keeps a box, a symbol and a text per tile (kit.loom:311).
3. media-grid-zoom: hand-written C++ item with one node per tile (src/ZoomGrid.cpp:320 and updatePaintNode), no QML item, layout or animation per tile. It is a best case for Qt, not a usual Qt program.
4. media-grid-fling: "N selected" fades as a whole between texts (qml/CrossfadeText.qml:36). Loom morphs it by parts (textMorph, media-grid-fling.loom:13). Seen.
5. sticker-grid-fling and chat: all 60 pictures of a sticker are uploaded once as a sheet (src/Sticker.cpp:22) and a frame only moves the source rectangle (:63). Loom uploads a picture whenever a sticker shows its next frame (Devkit/desktop/Sources/LoomDesktop/BenchPictures.swift, sticker). This bears on the sticker ratios.
6. search-typing: lower case text is made at load (src/Records.cpp:12 and 34). The Loom scene calls lower() inside the filter (search-typing.loom:5 and 6).
7. search-typing: people only slide (qml/SearchTyping.qml:84). The Loom scene also has .transition(.pop) (search-typing.loom:23). At step 32 the two strips are at different places. Seen. The README of the baseline says both put them there at once: that is no longer so.
8. chat-fling-live: at most 5 reactions (qml/Bubble.qml:177), Loom 6 (kit.loom:260), without its .transition(.pop). The wallpaper is a finished picture (qml/ChatFlingLive.qml:9), Loom has a gradient (kit.loom:305).
9. The script of every step is parsed before the start (src/Runner.cpp:78). Loom makes the values of a step inside the step (Bench.swift:114).

More or other:
10. Late photos: at step 100 of media-grid-fling 8 tiles of the last row of Qt still show their plain color, 1 in Loom. Seen. Qt asks when a tile becomes visible (qml/MediaTile.qml:22, cacheBuffer 0). Fewer photos on screen also means less to draw.
11. media-grid-fling: the whole grid goes through an extra layer for the blur of the bar (qml/MediaGridFling.qml:20), so Qt fills more pixels. This bears on the llvmpipe share.
12. The bounce of a pressed sticker is OutBack over 500 ms (qml/StickerGridFling.qml:133), Loom uses its spring.
13. Text: Qt lays formatted text out again only when its content, font or width changes (src/FormattedText.cpp, setContent), after a keystroke for every visible row whose text or match changed. No missing layout found.

No shadow is missing: qml/Bubble.qml with shaders/bubble.frag draws the one of the chat, the other scenes have none. The numbers were not corrected for this list. Points 1 to 9 favour Qt, 11 favours Loom, 10 can go either way.

## What this machine cannot say
- A real GPU: with lavapipe 71 to 86 % of the time of Loom is driver threads, and those threads would be gone. "Without driver" is the nearest guess, not a measurement. GPU time and GPU memory are not measured.
- Windows and macOS, Wayland, a real display with its own rate (Xorg dummy here).
- p99 is the third largest of 240 values: single rounds move it by up to 20 %.
- Virtual machine with 4 cores, 2 of them for the program.

Not run: the GTK program (not asked for), the picture hashes of turns.py (moving), so no table over changed frames only.

Commands: scripts/sides.sh, rounds.py, table.py, verdict.py, count-qt.sh, count-table.py, shots.py in scripts/. Loom counts: `JOBS=2 count.sh main-sse:SCENE` of the tools, unchanged. Timed rounds:
`rounds.py cpu data SCENES 5 2,3 "${VULKAN[@]}" "${SHIPPED[@]}" "${QT[@]}"`.
