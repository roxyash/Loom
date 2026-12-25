# KEY qt: LoomDesktop of today's main against the Qt programs

Main: TelegramMessenger/Loom bed2597945bfa048617b45770abc6ebe97177810. Qt programs, exporter and frame meter: origin/native-linux-final 2de1abd5b6acb87984655c634585b33ec9d82552, folder Benchmarks/NativeBaseline. Build: scripts/setup.md.

## 13:23 UTC First answer: processor time of all threads per frame, today's main / Qt
5 rounds in turns, cores 2 and 3, median of the ratios of one round (least to greatest).

| scene | same Vulkan driver (GPUI_RENDERER=wgpu) | as shipped on this machine (renderer of GPUI on the processor) |
|---|---|---|
| media-grid-zoom |  1.33 (1.26 to 1.42)  |  0.45 (0.44 to 0.49)  |
| media-grid-fling |  0.76 (0.68 to 0.78)  |  0.14 (0.13 to 0.15)  |
| search-typing |  1.11 (0.99 to 1.11)  |  0.33 (0.31 to 0.35)  |

- Without a real GPU LoomDesktop no longer uses the software driver: GPUI draws with its own processor renderer (gpui e66a0f5, crates/gpui_platform_linux/src/linux/renderer.rs). Qt fills its pixels with llvmpipe. The right column is what a user of such a machine pays, but it compares two rasterisers, not two frameworks. The left column puts both on llvmpipe.
- Main thread alone Loom is above Qt in all three, but Qt draws on a render thread. `own` below is the whole process without the threads of the Vulkan driver.

### Same driver
| scene | value | loom | loom-again | loom / loom-again | qt | loom / qt |
|---|---|---|---|---|---|---|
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

### As shipped
| scene | value | loom-shipped | loom-shipped-again | loom-shipped / loom-shipped-again | qt | loom-shipped / qt |
|---|---|---|---|---|---|---|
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

Command: `. scripts/sides.sh; python3 scripts/rounds.py cpu data media-grid-zoom,media-grid-fling,search-typing 5 2,3 "${VULKAN[@]}" "${SHIPPED[@]}" "${QT[@]}"`. Raw: data/cpu-*.jsonl. All values are ms per scripted frame, all 240 frames.
