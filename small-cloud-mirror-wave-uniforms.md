# LoomUI: write the uniforms of a glass wave into one array

## Key change

`LoomGlassWaveLayout.uniforms` reserves its 52 numbers once and appends to them, instead of joining four arrays into new ones.

## Reason

A glass wave (the level display of a voice bar) fills these uniforms on every frame, once for each of its passes: one without glass, four with it.

## Screenshot/video result

Nothing visible changes. The driver gets the same numbers before and after, for the bar and the disc.

## Testing

Machine: Intel Xeon 2.10 GHz (4 cores), Ubuntu 24.04, Swift 6.2.3 from the official image, release build. Measured on commit 7cf14a41 and then rebased on a newer main that does not touch these files. Method: a small driver that is not committed calls the function with made-up data. Time is the median of five ABBA blocks pinned to one core. Instructions come from Callgrind, as the difference between a run and one twice as long.

| Operation | Before | After | Saved |
| --- | --- | --- | --- |
| Bar, one pass | 185.7 ns | 121.0 ns | 35.1 % |
| Same, instructions | 2,060 | 1,243 | 39.7 % |
| Disc, one pass | 269.3 ns | 124.6 ns | 53.7 % |
| Same, instructions | 2,916 | 1,237 | 57.6 % |

A new test checks the order of all parts for the bar and the disc. It fails when the wrong rim is used.

On commit 7cf14a41 with all six pieces of this series applied together, the tests of the root package on Linux: 7,014 run, 2 skipped, 0 failures (debug build). They were not run again after the rebase or on this branch alone.

Not measured: frame time on macOS, energy and memory. The macOS host that calls this code does not build on Linux, so that it runs per frame is read from the source, and no arena scene was profiled. The gain is at most about 0.6 us for each wave and frame. These are micro timings, not frame times.

## Confirmation

No unsafe code (`scripts/unsafe-diff.sh` is clean), no comments, no public API change, no new dependencies, no bench or fixture edits.
