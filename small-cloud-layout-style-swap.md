# LoomCore: apply a changed property without copying the whole style twice

Branch: `small-cloud-layout-style-swap`

## Key change

`Element.updateStyle` swaps the stored style itself instead of going through the computed `storedStyle`. The five places that wrote one field with `e.storedStyle.x = y` now use `updateStyle` too. 

## Reason

`storedStyle` is a getter and a setter over `styleValue`. A swap through it reads a full copy of the 344 byte `Style`, with a retain for every reference in it, and writes it back. Every property that was applied while a view is built or updated paid for that twice. The swap of the stored field moves the bytes and touches no reference count.

## Screenshot/video result

Nothing visible changes. Checked: 12 `--shot` pictures of LoomDesktop are the same bytes before and after, and the frame, scroll offset, content size and row offsets of every view are equal in all 35 bench scenes over 240 frames each.

## Testing

Machine: 4 core Intel Xeon at 2.10 GHz (virtual), Ubuntu 24.04, Swift 6.2.3 from the official `swift:6.2.3-noble` image. Base commit for all numbers: `20c3db22`. The branch itself sits on `66c24c56`.

Release builds of both sides. Two measurements:

- **Real bench:** `LoomDesktop --bench window-resize --frames 60` under Callgrind, instructions inside `Bench.frame` only (400 frames, with the still ones after the script).
- **Layout pass:** all 35 scenes of `Benchmarks/LoomLayoutBench`, played for 60 frames through `LoomLayoutSession.layout` alone with a simple text measurer, by a small program that is not part of this change. Instructions from Callgrind, time as the median of five ABBA blocks on one core (each slot is the median of seven runs of 600 frames).

"Own" is the work of a function with the runtime calls it makes itself (retain, release, copies, access checks), without the Loom functions below it.

| What | Before | After | Saved |
|---|---:|---:|---:|
| Real bench, `evaluateProps`, own | 4.90 M | 3.43 M | 29.9 % |
| Real bench, `applyProp`, own | 1.19 M | 0.60 M | 49.3 % |
| Real bench, all frames with painting | 1456.5 M | 1456.7 M | none (noise) |
| 35 scenes, `evaluateProps`, own | 121.47 M | 87.13 M | 28.3 % |
| 35 scenes, `applyProp`, own | 13.18 M | 6.82 M | 48.2 % |
| 35 scenes, whole layout pass | 1250.0 M | 1209.7 M | 3.2 % (1.1 to 8.4 % per scene, none got slower) |
| Layout pass time, profile-parallax | 56.1 µs | 51.8 µs | 8.6 % |
| Layout pass time, nested-cards | 66.0 µs | 61.7 µs | 6.4 % |
| Layout pass time, media-grid-zoom | 56.1 µs | 53.4 µs | 4.3 % (about the noise) |

An A against A control on this machine moved by up to 4 % in either direction, so differences of that size in time mean nothing. The saving in time is the median over the five blocks. This is the time of the layout pass, not frame time: painting is most of a frame, and the saving does not show in the total of the real bench. Frame time was not measured.

Tests: `testChangingOneRareValueOfAViewKeepsItsOthersAndOtherRows` changes one value of one row and checks the others in it and in the rows that share its static style. It fails when the edit loses the old values. LoomTests with only this commit on `66c24c56`: 3,307 tests, 2 skipped, 0 failures. All five small-cloud-layout branches together: the other root test targets on `ca4b7c23` 3,791 tests, 0 failures; Devkit/desktop on `66c24c56` with a software GPU 1,895 tests, 0 failures.

## Confirmation

- [x] No unsafe code, `scripts/unsafe-diff.sh` is clean.
- [x] No comments in code, no new dependency, no public API change, no bench or fixture edit.
- [x] Only LoomCore changes. Core Animation, GPUI on macOS and Windows were not run.
