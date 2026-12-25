# KEY gtk: LoomDesktop against GTK 4

LoomDesktop: TelegramMessenger/Loom main bed2597945bfa048617b45770abc6ebe97177810, full package of Devkit/desktop/package.sh (with the x86-64-v3 library), always GPUI_RENDERER=wgpu. GTK program, exporter and frame meter: origin/native-linux-final 2de1abd5b6acb87984655c634585b33ec9d82552. Build: scripts/setup.md.
## 14:05 UTC The GTK program runs with both versions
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
