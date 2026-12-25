# KEY fling: make media-grid-fling cheap

Base: newest main of TelegramMessenger/Loom. Read first: issue #1384 with its comments, Devkit/desktop/README.md (row replay), Devkit/desktop/Sources/LoomDesktop/{RowReplay,Painter,Screen}.swift, Devkit/gpui/src/desktop/{stage,window}.rs and stage/replay.rs, and branch `carry-finished-scene` of origin (stage/carry.rs: a finished scene is kept with the places of its parts and moved to a later time; the painter does not use it yet).

Known: media-grid-fling was 4.1 M main-thread instructions per step on an older main, about 2.8 times a Qt app that does the same. A fling frame is nearly the frame before, moved by the scroll offset: a few rows come in, a few go out, the scroll bar moves. In media-grid-zoom the same idea (a frame that only brings a later time or offset moves the finished scene) went from 10.5 to 3.2 M.

1. Build main, count media-grid-fling, media-grid-zoom, chat-fling-live, sticker-grid-fling once each: the baseline of the day on x86_64. Push it.
2. Split a fling step of media-grid-fling: which steps are there (scroll only, new row, landing, selection, idle), what each costs, and how much of it is Swift walking, replaying rows, building the scene, drawing. Use inclusive costs from callgrind and a ladder of switches (leave one part out at a time). Push the table.
3. Lower bound: what would a step cost if the scene were only moved by the offset (the row edges cut new, rows coming in painted alone)? Write the arithmetic down before building. If the bound saves less than 25 % of the mean, say so and look for the next largest part instead.
4. Build the smallest experiment that shows it, on top of `carry-finished-scene` if that helps: `check-fling-1`. A row that comes into sight is painted alone, everything else is moved. Count and compare all 240 pictures. Right pictures count more than a low number: a step that falls back to a full frame must be counted as such and the reasons listed.
5. Go on improving until the mean is under half of main or you can say with numbers why not. After each finished step push the state.
Not yours: the zoom itself (branch zoom, somebody else ports it), photos that arrive late, memory (#1382), the chat.
