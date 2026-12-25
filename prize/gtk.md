# KEY gtk: LoomDesktop against GTK 4, the native side the task names first for Linux

#1384 names "a native GTK 4 (GSK, Vulkan) or Qt Quick (RHI) rendering of the same scenes". Session qt measures Qt. You measure GTK, it draws on its main thread as LoomDesktop does.
Last comparison (main e82a3fd3, 24 December), LoomDesktop / GTK 4.20: zoom main thread mean 3.08, median 3.86, p99 1.22, all threads 3.12; fling 1.84, 2.44, 0.32, 1.66; search 1.08, 1.16, 0.58, 1.05. Memory is below GTK everywhere.

1. Branch `native-linux-final` (2de1abd5) of origin, folder Benchmarks/NativeBaseline: README, the GTK program, the meter, turns.py. Build the GTK program against GTK 4.20 (the libraries of Ubuntu 25.10, the README says how; if they are blocked here, a docker image ubuntu:25.10 works as source) and also against the 4.14 of this machine. The exporter of the data is there too. The branch `verify-qt` has scripts/setup.md of the neighbour session, take from it what helps.
2. Read the GTK program before you trust it: every place where it does more or less than the Loom scene, with file and line. No change yet.
3. Packages: main bed25979 with package.sh. In its environment always `GPUI_RENDERER=wgpu`, so that both sides use the same Vulkan driver. Say so in the table.
4. First answer, within about 60 minutes: media-grid-zoom, media-grid-fling, search-typing, 5 rounds in turns pinned to the same two cores, nothing else running: Loom, Loom again, GTK 4.20, GTK 4.14. Main thread median, mean, p95, p99, all threads without the threads of the driver, peak memory. Ratio Loom / GTK as the median of the ratios of one round. Push it.
5. Then the zoom candidate: branch `check-wheel-2` (or the highest number of check-wheel-* at that time; session `whole` checks its pictures and tests, look at `verify-whole` for fixes). The same rounds with main, candidate and GTK 4.20.
6. Then branch `check-fling-1` or the highest number for the fling, and what `verify-search` recommends for the search (calm and away), if they compile.
7. chat-fling-live and sticker-grid-fling if the GTK program has them, else say so.
Report: one table scene x condition with the ratio and "met" or "not met" (at or below), first for main, then for the candidate; then the list of what is not met, largest ratio first.
