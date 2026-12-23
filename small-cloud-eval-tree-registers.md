# Reuse the registers of a compiled expression between evaluations

Branch: `small-cloud-eval-tree-registers`

## Key change

A `FastTree` keeps its register array and lends it to each run. It used to allocate a new array for every evaluation.

## Reason

Expressions of numbers and conditions that are evaluated often run as a small register program. Each run allocated and freed an array of registers, which took more than half of the instructions of the run. The array has a fixed size of at most 255 registers per expression, and it is made on the first run.

## Screenshot/video result

Nothing visible changes. The key, frame, text, opacity and tap action of every view, and the number of evaluations, are equal before and after in all 34 scenes over 240 frames each. Six `--shot` pictures of LoomDesktop (home, welcome, welcome after clicks, typing and scrolling, glass, input, cards) are the same bytes before and after.

## Testing

Machine: 4 virtual cores of an Intel Xeon, Ubuntu 24.04, Swift 6.2.3 from the official `swift:6.2.3-noble` image, Release builds. Base commit for the numbers: `4023ab5b`.

- **Eval and layout pass:** the 34 scenes of `Benchmarks/LoomLayoutBench`, 240 frames each, played through `LoomLayoutSession.layout` with a simple text measurer by a small program that is not part of this change. Wheel, hover, state changes and list operations are played, presses and drags are not. Instructions from Callgrind. Time is the median of five ABBA blocks on one core, each slot the median of nine runs, for all 240 frames together.
- **Real bench:** `LoomDesktop --bench stories-collapse --frames 60` under Callgrind, all 710 frames it draws, `Bench.frame` and `Bench.tick` only.

| What | Before | After | Saved |
|---|---:|---:|---:|
| Real bench, `runTree`, stories-collapse | 2.74 M | 1.54 M | 43.8 % |
| `runTree`, stories-collapse | 15.12 M | 8.16 M | 46.1 % |
| `runTree`, sticker-grid-fling | 5.21 M | 2.87 M | 44.9 % |
| `runTree`, profile-parallax | 20.69 M | 16.89 M | 18.3 % |
| Whole pass, stories-collapse | 126.25 M | 119.27 M | 5.5 % |
| Whole pass, sticker-grid-fling | 50.42 M | 48.06 M | 4.7 % |
| Whole pass, media-grid-fling | 94.13 M | 94.43 M | -0.3 % |
| Pass time, stories-collapse | 13.841 ms | 13.312 ms | 3.7 % |
| Pass time, sticker-grid-fling | 4.534 ms | 4.413 ms | 2.9 % |
| Pass time, media-grid-fling | 9.020 ms | 9.016 ms | none |

No expression of media-grid-fling has a register program, and the scene needs 0.3 % more instructions. Its time does not change. The base against itself moved by at most 0.2 % in time. The saving is far too small to show in the total of the real bench. This is the time of evaluation and layout, not frame time. Painting is most of a frame. Frame time was not measured.

Tests ran on `08c8b1a7`, the branch was then moved to `fac66973` without conflicts. Root package `swift test`: 7109 tests, 2 skipped, 0 failures. An earlier run on `2c76b395` had one failure, `AudioStopTests.testAPitchChangeDuringTheWaitCoversTheWholeSound`, a test that sleeps, while release builds loaded the machine. It then passed 15 of 15 runs. `Devkit/desktop` `swift test`, with the three `small-cloud-eval` branches together on `08c8b1a7`: 1923 tests, 0 failures. New `testATreeForgetsTheRegistersOfItsLastRun`: one tree that takes turns between branches and missing values gives the same values and steps as a fresh tree. It fails when a branch leaves its register unwritten.

## Confirmation

- [x] No unsafe code, comments in code, new dependencies or unbounded caches. `scripts/unsafe-diff.sh` is clean.
- [x] No API change, no bench or fixture edits.
