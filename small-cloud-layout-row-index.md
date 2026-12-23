# LoomCore: read the index of a lazy row without copying its value

Branch: `small-cloud-layout-row-index`

## Key change

`LocalScope.lastInt` reads the last local as an integer in place. The list, grid and session loops over built rows use it instead of `locals.last?.asInt`. 

## Reason

Every layout pass asks every built row for its index several times, to keep the rows in order, to note where they are and to release distant ones. `last` is the generic collection version, copies the `Value` with its reference count and hands it to the `asInt` switch. The index is always an integer there.

## Screenshot/video result

Nothing visible changes. Checked: 12 `--shot` pictures of LoomDesktop are the same bytes before and after, and the frame, scroll offset, content size and row offsets of every view are equal in all 35 bench scenes over 240 frames each.

## Testing

Machine: 4 core Intel Xeon at 2.10 GHz (virtual), Ubuntu 24.04, Swift 6.2.3 from the official `swift:6.2.3-noble` image. Base commits: `20c3db22` for the real bench, `ca4b7c23` for the layout pass. The branch itself sits on `2a8586ef`.

Release builds of both sides. Two measurements:

- **Real bench:** `LoomDesktop --bench window-resize --frames 60` under Callgrind, instructions inside `Bench.frame` only (400 frames, with the still ones after the script).
- **Layout pass:** all 35 scenes of `Benchmarks/LoomLayoutBench`, played for 60 frames through `LoomLayoutSession.layout` alone with a simple text measurer, by a small program that is not part of this change. Instructions from Callgrind, time as the median of five ABBA blocks on one core (each slot is the median of seven runs of 600 frames).

"Own" is the work of a function with the runtime calls it makes itself (retain, release, copies, access checks), without the Loom functions below it.

| What | Before | After | Saved |
|---|---:|---:|---:|
| Real bench, `settleVisibleRows` with `orderRealizedRows`, own | 2.30 M | 0.82 M | 64.5 % |
| Real bench, all frames with painting | 1456.5 M | 1454.3 M | 0.15 % |
| 35 scenes, `orderRealizedRows` | 15.81 M | 5.27 M | 66.7 % |
| 35 scenes, `recordPlacedRows` | 74.45 M | 64.83 M | 12.9 % |
| 35 scenes, `lazyGrid`, own | 6.37 M | 5.72 M | 10.2 % |
| 35 scenes, whole layout pass | 1250.6 M | 1227.5 M | 1.85 % (0.06 to 7.6 % per scene, none got slower) |
| Layout pass time, emoji-picker-fling | 82.1 µs | 76.4 µs | 6.5 % |
| Layout pass time, sticker-grid-fling | 29.3 µs | 27.3 µs | 9.7 % |

An A against A control on this machine moved by up to 4 % in either direction, so differences of that size in time mean nothing. The saving in time is the median over the five blocks. This is the time of the layout pass, not frame time, which was not measured.

Tests: `testTheIndexOfARowReadsEveryKindOfLastValue` compares `lastInt` with `asInt` for every kind of value, after the count shrinks and for an empty scope. It fails when one kind is read differently. The list and grid tests cover the loops. LoomTests with only this commit on `ca4b7c23`: 3,312 tests, 2 skipped, 0 failures. All five small-cloud-layout branches together: the other root test targets on `ca4b7c23` 3,791 tests, 0 failures; Devkit/desktop on `66c24c56` with a software GPU 1,895 tests, 0 failures.

## Confirmation

- [x] No unsafe code, `scripts/unsafe-diff.sh` is clean.
- [x] No comments in code, no new dependency, no public API change, no bench or fixture edit.
- [x] Only LoomCore changes. Core Animation, GPUI on macOS and Windows were not run.
