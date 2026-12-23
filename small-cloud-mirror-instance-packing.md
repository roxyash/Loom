# LoomUI: pack the cells of shader instances without an array for each instance

## Key change

The place of an atlas cell and the box of an instance are `SIMD4<Float>` instead of arrays of four floats.

## Reason

When a `MetalView(instances:)` draws, each instance made up to three short arrays only to copy their numbers into the buffer.

## Screenshot/video result

Nothing visible changes. The packed buffer of 120 instances is the same before and after, with and without a grid atlas.

## Testing

Machine: Intel Xeon 2.10 GHz (4 cores), Ubuntu 24.04, Swift 6.2.3 from the official image, release build. Measured on commit 7cf14a41 and then rebased on a newer main that does not touch these files. Method: a small driver that is not committed calls the function with made-up data. Time is the median of five ABBA blocks pinned to one core. Instructions come from Callgrind, as the difference between a run and one twice as long.

| Operation | Before | After | Saved |
| --- | --- | --- | --- |
| 120 instances, no atlas | 8.86 us | 7.00 us | 21.6 % |
| Same, instructions | 80,671 | 53,913 | 33.2 % |
| 120 instances, grid atlas | 18.4 us | 11.6 us | 36.8 % |
| Same, instructions | 205,710 | 109,952 | 46.5 % |

A new test packs three instances with different cells. It fails when the default box is wrong.

On commit 7cf14a41 with all six pieces of this series applied together, the tests of the root package on Linux: 7,014 run, 2 skipped, 0 failures (debug build). They were not run again after the rebase or on this branch alone.

Not measured: frame time on macOS, energy and memory. The macOS host that calls this code does not build on Linux, so that it runs per frame is read from the source, and no arena scene was profiled. No arena scene uses instances. Glyph atlases were not measured. These are micro timings, not frame times.

## Confirmation

No unsafe code (`scripts/unsafe-diff.sh` is clean), no comments, no public API change, no new dependencies, no bench or fixture edits.
