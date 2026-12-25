# KEY fling: make media-grid-fling cheap

STATE 21:15 UTC, nothing falls away: main b692297d does NOT compile on Linux (LayerHostSlot.swift of LoomUI uses LoomLayerHost.contentSlot, the portable host has none; found by KEY ready, verify-ready 625d59d5). The very next commit in main, 5985f907, adds that one line and nothing else. So take 5985f907 wherever b692297d is named, for main AND for the branch, or put the line into Sources/LoomUI/Portable/PortableLayers.swift (`weak var contentSlot: LoomLayerHostSlot?` after foregroundSlot) as a throwaway patch on both sides. If a build of b692297d is running, look at once whether it has died there. Main has 17 more commits after it by now (b3837705): NOT needed, stay on 5985f907 until everything is counted.

STATE 14:40 UTC: 17a7a1e3 is under half of main with equal pictures, that was the aim. No more new ideas on it now, make it ready:
1. The second count of main and 17a7a1e3 side by side on a quiet machine, 3 runs each, so that the last line is no scatter.
2. Pictures of 17a7a1e3 against main in media-grid-zoom, chat-fling-live, sticker-grid-fling, search-typing, chat-stream-burst (240 steps each) and media-grid-fling with GPUI_RENDERER=cpu. Counts of the same scenes: none may get dearer by more than 0.2 %, else say which commit does it. Peak memory of main and 17a7a1e3 in the fling.
3. Full suites on 17a7a1e3: Rust library tests, LoomDesktop, root package. Failures with name and cause.
4. Guard table: every new `guard`, `if` and early return that keeps a picture right is taken out one at a time (a patch, one build for several if they can be switched by an environment variable in a throwaway branch), and the table says which test notices. No test notices: write the test. The maintainers asked for exactly this.
5. `git merge-tree` of 17a7a1e3 with check-wheel-6 (3dedac93) and with check-search-1 (ce0ca7ca): only the list of files and places that collide and which of the two should win, no merge.
6. Last: `check-fling-5`, the same end state on the newest main in few readable commits, no throwaway switches.
Push after each step.

Base: newest main of TelegramMessenger/Loom. Read first: issue #1384 with its comments, Devkit/desktop/README.md (row replay), Devkit/desktop/Sources/LoomDesktop/{RowReplay,Painter,Screen}.swift, Devkit/gpui/src/desktop/{stage,window}.rs and stage/replay.rs, and branch `carry-finished-scene` of origin (stage/carry.rs: a finished scene is kept with the places of its parts and moved to a later time; the painter does not use it yet).

Known: media-grid-fling was 4.1 M main-thread instructions per step on an older main, about 2.8 times a Qt app that does the same. A fling frame is nearly the frame before, moved by the scroll offset: a few rows come in, a few go out, the scroll bar moves. In media-grid-zoom the same idea (a frame that only brings a later time or offset moves the finished scene) went from 10.5 to 3.2 M.

1. Build main, count media-grid-fling, media-grid-zoom, chat-fling-live, sticker-grid-fling once each: the baseline of the day on x86_64. Push it.
2. Split a fling step of media-grid-fling: which steps are there (scroll only, new row, landing, selection, idle), what each costs, and how much of it is Swift walking, replaying rows, building the scene, drawing. Use inclusive costs from callgrind and a ladder of switches (leave one part out at a time). Push the table.
3. Lower bound: what would a step cost if the scene were only moved by the offset (the row edges cut new, rows coming in painted alone)? Write the arithmetic down before building. If the bound saves less than 25 % of the mean, say so and look for the next largest part instead.
4. Build the smallest experiment that shows it, on top of `carry-finished-scene` if that helps: `check-fling-1`. A row that comes into sight is painted alone, everything else is moved. Count and compare all 240 pictures. Right pictures count more than a low number: a step that falls back to a full frame must be counted as such and the reasons listed.
5. Go on improving until the mean is under half of main or you can say with numbers why not. After each finished step push the state.
Not yours: the zoom itself (branch zoom, somebody else ports it), photos that arrive late, memory (#1382), the chat.
