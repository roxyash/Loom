# Remember the last eight parsed keyframe records instead of one

Branch: `small-cloud-eval-keyframe-memo`

## Key change

`LoomKeyframes.parse` remembers the last eight records and their results. It used to remember one. The oldest entry is replaced.

## Reason

`keyframes` is parsed again for every view that is built or patched. Screens use a few different records in turn, for example three typing dots with their own offsets, and each of them pushed the previous one out. In 240 frames of chatlist-live all 105 parses missed, now 3 do.

## Screenshot/video result

Nothing visible changes. The key, frame, text, opacity and tap action of every view, and the number of evaluations, are equal before and after in all 34 scenes over 240 frames each. Six `--shot` pictures of LoomDesktop (home, welcome, welcome after clicks, typing and scrolling, glass, input, cards) are the same bytes before and after.

## Testing

Machine: 4 virtual cores of an Intel Xeon, Ubuntu 24.04, Swift 6.2.3 from the official `swift:6.2.3-noble` image, Release builds. Base commit for the numbers: `4023ab5b`.

- **Eval and layout pass:** the 34 scenes of `Benchmarks/LoomLayoutBench`, 240 frames each, played through `LoomLayoutSession.layout` with a simple text measurer by a small program that is not part of this change. Wheel, hover, state changes and list operations are played, presses and drags are not. Instructions from Callgrind. Time is the median of five ABBA blocks on one core, each slot the median of nine runs, for all 240 frames together.
- **Real bench:** `LoomDesktop --bench chatlist-live --frames 60` under Callgrind, all frames it draws, `Bench.frame` and `Bench.tick` only.

| What | Before | After | Saved |
|---|---:|---:|---:|
| Real bench, `LoomKeyframes.parse`, chatlist-live | 1.63 M | 0.26 M | 84.3 % |
| `LoomKeyframes.parse`, chatlist-live | 3.12 M | 0.37 M | 88.0 % |
| `LoomKeyframes.parse`, everything-window | 11.77 M | 3.38 M | 71.3 % |
| `LoomKeyframes.parse`, chatlist-animated-rows | 8.15 M | 2.94 M | 64.0 % |
| Whole pass, chatlist-animated-rows | 56.41 M | 51.01 M | 9.6 % |
| Whole pass, everything-window | 158.53 M | 149.84 M | 5.5 % |
| Whole pass, chatlist-live | 64.71 M | 61.93 M | 4.3 % |
| Pass time, chatlist-animated-rows | 6.173 ms | 5.769 ms | 6.6 % |
| Pass time, chatlist-live | 7.401 ms | 7.110 ms | 3.9 % |

Scenes whose records never repeat gain nothing. The largest increase of any scene is 0.2 % (media-grid-zoom), its time was not measured. The base against itself moved by 0.2 % in time. The total of the real bench went from 2687.1 M to 2685.5 M. This is the time of evaluation and layout, not frame time. Painting is most of a frame. Frame time was not measured.

Tests ran on `08c8b1a7`, the branch was then moved to `fac66973` without conflicts. Root package `swift test`: 7109 tests, 2 skipped, 0 failures. `Devkit/desktop` `swift test`, with the three `small-cloud-eval` branches together on `08c8b1a7`: 1923 tests, 0 failures. New `testKeyframesThatTakeTurnsKeepTheirOwnValues`: groups of 2, 8 and 17 records in turn keep their own tracks, duration and restart value. It fails when the wrong remembered result is returned.

## Confirmation

- [x] No unsafe code, comments in code, new dependencies or unbounded caches. `scripts/unsafe-diff.sh` is clean.
- [x] No API change, no bench or fixture edits.
