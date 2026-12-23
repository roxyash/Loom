# LoomUI: round the clip of a glass and cut the glasses below it without temporary arrays

## Key change

`MetalGlassBatchLayout.pixels` rounds the four edges in one vector instead of two arrays, and `MetalGlassPlacement.scissor` uses its optional clip directly instead of a default array.

## Reason

When a window shows several Metal glasses, their shared layout is built again for a drawing pass and rounds the clip of each glass. The cut runs for each glass that lies below another one.

## Screenshot/video result

Nothing visible changes. The driver gets the same rectangles before and after.

## Testing

Machine: Intel Xeon 2.10 GHz (4 cores), Ubuntu 24.04, Swift 6.2.3 from the official image, release build. Measured on commit 7cf14a41 and then rebased on a newer main that does not touch these files. Method: a small driver that is not committed calls the function with made-up data. Time is the median of five ABBA blocks pinned to one core. Instructions come from Callgrind, as the difference between a run and one twice as long.

| Operation | Before | After | Saved |
| --- | --- | --- | --- |
| Rounding a clip | 124.9 ns | 52.9 ns | 57.5 % |
| Same, instructions | 1,430 | 643 | 55.0 % |
| Cut without a clip | 13.6 ns | 3.2 ns | 76.7 % |
| Same, instructions | 157 | 49 | 68.8 % |

A new test checks each edge on its own, negative edges and invalid numbers. It fails when only one edge is checked. The cut is covered by the test that was there.

On commit 7cf14a41 with all six pieces of this series applied together, the tests of the root package on Linux: 7,014 run, 2 skipped, 0 failures (debug build). They were not run again after the rebase or on this branch alone.

Not measured: frame time on macOS, energy and memory. The macOS host that calls this code does not build on Linux, so that it runs per frame is read from the source, and no arena scene was profiled. The cut with a clip was not measured. The gain is about 70 ns for each glass, so it is small next to a drawing pass. These are micro timings, not frame times.

## Confirmation

No unsafe code (`scripts/unsafe-diff.sh` is clean), no comments, no public API change, no new dependencies, no bench or fixture edits.
