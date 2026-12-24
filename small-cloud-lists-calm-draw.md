# LoomDesktop: look for shaking and pressed glass views once per frame instead of at every view

## Key change

`Painter.draw` asked at every view whether something shakes, and `shaken` returned a copy of the whole canvas even when nothing did. It also read `swells` at every view. Both only start from input, between two paints, so `paint` now looks once at the start of the frame. The body of `draw` moved to `drawBox`, which takes the canvas it was given.

## Reason

The copy, its retains and releases and two exclusivity checks ran for every drawn view of every scene.

## Screenshot/video result

Nothing visible changes. A new test compares pictures: a shaking view is drawn 3 points beside its place and is back once the shake settles. The demo screens at scale 1 and 1.5 were the same bytes as before on an earlier base (1a04105).

## Testing

| | |
|---|---|
| Machine | 4 virtual cores, Intel Xeon 2.30 GHz, Linux, Xvfb with lavapipe |
| Base commit measured | 578159c |
| Method | Callgrind of `LoomDesktop --bench NAME --frames 60`, release build, all frames; time as the median of five ABBA blocks on one core, one process at a time |

| | before | after | saved |
|---|---|---|---|
| `shaken`, chatlist-live, instructions per frame | 81,457 | 0 | 100 % |
| `shaken`, nested-cards, instructions per frame | 45,672 | 0 | 100 % |
| Main thread, chatlist-live, instructions per frame | 2,995,949 | 2,901,146 | 3.2 % |
| Main thread, nested-cards, instructions per frame | 1,815,606 | 1,763,349 | 2.9 % |
| Main thread, chatlist-live, median frame time | 1.748 ms | 1.717 ms | 3.5 % (blocks 1.7 to 4.3 %) |

The saved time is the median of the five block ratios. Together with the canvas and keyframe changes no scene of the six (chatlist-live, chatlist-folders, chat-selection, search-results-fling, push-while-streaming, nested-cards) needs more instructions, 0.8 to 7.3 % fewer on the main thread. Not measured alone in the other four scenes, nor on Windows and macOS.

`swift test` in `Devkit/desktop` on 812e2e4, together with the other two Swift changes of this series: 2,039 passed. Each was not run through the whole suite alone. `Devkit/gpui` and `Sources` are not touched.

## Confirmation

- No unsafe code, no comments, no new dependency, no API change, no bench or fixture edits.
- `scripts/unsafe-diff.sh` is clean.
