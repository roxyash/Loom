# LoomCore: measure a column without copying the style of each child

Branch: `small-cloud-layout-column-shares`

## Key change

`takesShare` reads the width or height share through two small accessors on `Element`. 

## Reason

`measureColumn` asks each child if it takes a share of the width. In that loop the child is borrowed, and `storedStyle.layoutBox` made the compiler copy the whole 344 byte `Style` of the child, with a retain and a release for every reference in it, to read one optional number.

## Screenshot/video result

Nothing visible changes. Checked: 12 `--shot` pictures of LoomDesktop are the same bytes before and after, and the frame, scroll offset, content size and row offsets of every view are equal in all 35 bench scenes over 240 frames each.

## Testing

Machine: 4 core Intel Xeon at 2.10 GHz (virtual), Ubuntu 24.04, Swift 6.2.3 from the official `swift:6.2.3-noble` image. Base commit for all numbers: `20c3db22`. The branch itself sits on `7f6662c5`.

Release builds of both sides. Two measurements:

- **Real bench:** `LoomDesktop --bench window-resize --frames 60` under Callgrind, instructions inside `Bench.frame` only (400 frames, with the still ones after the script).
- **Layout pass:** all 35 scenes of `Benchmarks/LoomLayoutBench`, played for 60 frames through `LoomLayoutSession.layout` alone with a simple text measurer, by a small program that is not part of this change. Instructions from Callgrind, time as the median of five ABBA blocks on one core (each slot is the median of seven runs of 600 frames).

"Own" is the work of a function with the runtime calls it makes itself (retain, release, copies, access checks), without the Loom functions below it.

| What | Before | After | Saved |
|---|---:|---:|---:|
| Real bench, `measureColumn`, own | 4.38 M | 0.90 M | 79.4 % |
| Real bench, all frames with painting | 1456.5 M | 1452.9 M | 0.25 |
| 35 scenes, `measureColumn`, own | 6.47 M | 1.36 M | 78.9 % |
| window-resize, whole layout pass | 154.4 M | 151.0 M | 2.2 % |
| 35 scenes, whole layout pass | 1250.0 M | 1244.9 M | 0.4 % |
| Layout pass time, window-resize | 273.8 µs | 268.4 µs | 1.8 % (within the noise) |

An A against A control on this machine moved by up to 4 % in either direction, so differences of that size in time mean nothing. The saving in time is the median over the five blocks. One scene, chatlist-reorder, first counted 0.5 % more instructions. That was the random hash seed of the process: with a fixed seed it is 34.49 M before and after. The gain in time is within the noise. Frame time was not measured.

Tests: `testOnlyAShareBelowTheWholeWidensAStackToTheOfferedLength` checks shares, margins and fixed sizes in a column, an overlay and a wrap. It fails when the two shares are mixed up. LoomTests with only this commit on `ca4b7c23`: 3,312 tests, 2 skipped, 0 failures. All five small-cloud-layout branches together: the other root test targets on `ca4b7c23` 3,791 tests, 0 failures; Devkit/desktop on `66c24c56` with a software GPU 1,895 tests, 0 failures.

## Confirmation

- [x] No unsafe code, `scripts/unsafe-diff.sh` is clean.
- [x] No comments in code, no new dependency, no public API change, no bench or fixture edit.
- [x] Only LoomCore changes. Core Animation, GPUI on macOS and Windows were not run.
