# LoomCore: read rarely set style values without exclusivity checks

Branch: `small-cloud-layout-style-boxes`

## Key change

`mutateStyleBox` takes the value out of its box, edits it and puts it back, so no closure runs while the box is being accessed. The box protocol only lets others read the value and gains `exchange`. 

## Reason

An edit used to run its closure inside a modify access of `box.v`. The compiler can then not prove that a read of `v` never overlaps an edit, and every read of `margin`, `minWidth`, `aspect`, `anchor`, `blur` and the other rarely set values called `swift_beginAccess`. Layout reads these for every view it measures and places. With the edit outside of the access most of these run-time checks are gone.

## Screenshot/video result

Nothing visible changes. Checked: 12 `--shot` pictures of LoomDesktop are the same bytes before and after, and the frame, scroll offset, content size and row offsets of every view are equal in all 35 bench scenes over 240 frames each.

## Testing

Machine: 4 core Intel Xeon at 2.10 GHz (virtual), Ubuntu 24.04, Swift 6.2.3 from the official `swift:6.2.3-noble` image. Base commit for all numbers: `20c3db22`. The branch itself sits on `ca4b7c23`.

Release builds of both sides. Two measurements:

- **Real bench:** `LoomDesktop --bench window-resize --frames 60` under Callgrind, instructions inside `Bench.frame` only (400 frames, with the still ones after the script).
- **Layout pass:** all 35 scenes of `Benchmarks/LoomLayoutBench`, played for 60 frames through `LoomLayoutSession.layout` alone with a simple text measurer, by a small program that is not part of this change. Instructions from Callgrind, time as the median of five ABBA blocks on one core (each slot is the median of seven runs of 600 frames).

"Own" is the work of a function with the runtime calls it makes itself (retain, release, copies, access checks), without the Loom functions below it.

| What | Before | After | Saved |
|---|---:|---:|---:|
| Real bench, all frames with painting | 1456.5 M | 1439.1 M | 1.2 % |
| Real bench, `sizeIn`, own | 3.81 M | 1.92 M | 49.6 % |
| Real bench, `visibleRowsByScroll` | 3.21 M | 0.83 M | 74.0 % |
| Real bench, `overlay`, own | 0.56 M | 0.37 M | 33.3 % |
| Real bench, `Look.init`, with callees | 9.97 M | 8.07 M | 19.1 % |
| 35 scenes, `sizeIn`, own | 14.40 M | 7.94 M | 44.8 % |
| 35 scenes, `overlay`, own | 14.27 M | 9.27 M | 35.0 % |
| 35 scenes, whole layout pass | 1250.0 M | 1230.3 M | 1.6 % (0.1 to 3.6 % per scene, none got slower) |
| Layout pass time, theme-switch | 34.1 µs | 31.6 µs | 9.0 % |
| Layout pass time, window-resize | 283.8 µs | 295.6 µs | none (0.5 %, within the noise) |

An A against A control on this machine moved by up to 4 % in either direction, so differences of that size in time mean nothing. The saving in time is the median over the five blocks. In window-resize the time of the layout pass did not change measurably, although the instructions went down. Frame time was not measured.

Tests: `testAnEditThatReadsTheOldValueKeepsTheRestOfItsBoxAndOfACopy` edits a shared and an unshared box and checks both styles. It fails when a shared box is replaced by an empty one. The existing copy on write tests cover all nine boxes. LoomTests with only this commit on `66c24c56`: 3,307 tests, 2 skipped, 0 failures. All five small-cloud-layout branches together: the other root test targets on `ca4b7c23` 3,791 tests, 0 failures; Devkit/desktop on `66c24c56` with a software GPU 1,895 tests, 0 failures.

## Confirmation

- [x] No unsafe code, `scripts/unsafe-diff.sh` is clean.
- [x] No comments in code, no new dependency, no public API change, no bench or fixture edit.
- [x] Only LoomCore changes. Core Animation, GPUI on macOS and Windows were not run.
