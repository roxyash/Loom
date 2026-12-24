# LoomDesktop: copy the canvas only for a view with a blend mode

## Key change

`Painter.paint` made a second copy of the canvas for every view, only to set the blend mode of its surface. A view without a blend mode now paints its surface on the canvas it has.

## Reason

Nearly no view has a blend mode, but all of them paid for the copy with its retains and releases.

## Screenshot/video result

Nothing visible changes. The pictures of `BlendTests` cover both ways: with the blend mode left out on purpose, four of its tests fail. The demo screens at scale 1 and 1.5 were the same bytes as before on an earlier base (1a04105).

## Testing

| | |
|---|---|
| Machine | 4 virtual cores, Intel Xeon 2.30 GHz, Linux, Xvfb with lavapipe |
| Base commit measured | 578159c with the change of small-cloud-lists-calm-draw |
| Method | Callgrind of `LoomDesktop --bench NAME --frames 60`, release build, all frames; time as the median of five ABBA blocks on one core, one process at a time |

| Instructions per frame | before | after | saved |
|---|---|---|---|
| Own work of `paint` and all canvas copies, chatlist-live | 126,378 | 84,622 | 33 % |
| Own work of `paint` and all canvas copies, nested-cards | 71,939 | 49,362 | 31 % |
| Main thread, chatlist-live | 2,901,146 | 2,873,887 | 0.9 % |
| Main thread, nested-cards | 1,763,349 | 1,747,488 | 0.9 % |

This is the smallest of the four. The median frame time of chatlist-live went from 1.717 to 1.667 ms, but one of the five blocks was 12 % slower and the others 0.7 to 17 % faster, so the time does not prove a gain of this size. Not measured alone in the other four scenes, nor on Windows and macOS.

`swift test` in `Devkit/desktop` on 812e2e4, together with the other two Swift changes of this series: 2,039 passed. Each was not run through the whole suite alone. `Devkit/gpui` and `Sources` are not touched.

## Confirmation

- No unsafe code, no comments, no new dependency, no API change, no bench or fixture edits.
- `scripts/unsafe-diff.sh` is clean.
