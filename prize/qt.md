# KEY qt: how far is today's main from a native app?

A fresh comparison for #1384 (and #1383): LoomDesktop of today's main against the Qt programs that do the same work.
1. Branch `native-linux-final` of origin has the Qt and GTK programs and the frame meter under Benchmarks/NativeBaseline with instructions; `native-linux-chat`, `native-linux-zoom` and `check-gtk` are earlier states. Read its README, build the Qt programs and the meter. Read the programs before you trust them: name every place where the native program does less or more than the Loom scene (missing animation, missing shadow, late photos, text that is not laid out again). A list with file and line, no change yet.
2. Build main with package.sh (LOOM_HOST_AVX2=0 is fine for counts, for times use the full package).
3. For media-grid-zoom, media-grid-fling, search-typing, chat-fling-live and sticker-grid-fling: 5 rounds in turns, pinned to the same cores: process CPU time per frame (all threads), p95 and p99 of the frame as tools/arena reads them, main-thread CPU, peak and settled memory. Loom against itself first: that is the scatter.
4. Main-thread instructions with callgrind for both sides, all 240 steps, mean and p99.
5. When branch `check-carry-1` exists in origin and compiles, add it as a third side.
Report: one table scene x condition with the ratio Loom / native and "met" or "not met" (at or below), then the list of what is not met, largest ratio first, and what the machine cannot say (real GPU, Windows, macOS).
