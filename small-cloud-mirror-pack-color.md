# LoomUI: pack the four channels of a mirrored color in one plain loop

## Key change

`GPUIColor.pack` uses a loop instead of `reduce` with a closure.

## Reason

The GPUI mirror packs a color on every frame for each layer whose background is animated, and once for each new color.

## Screenshot/video result

Nothing visible changes. The driver packs the same values before and after. A new test checks all 256 bytes of every channel in `Double`, `Float` and `CGFloat`.

## Testing

Machine: Intel Xeon 2.10 GHz (4 cores), Ubuntu 24.04, Swift 6.2.3 from the official image, release build. Measured on commit 7cf14a41 and then rebased on a newer main that does not touch these files. Method: a small driver that is not committed calls the function with made-up data. Time is the median of five ABBA blocks pinned to one core. Instructions come from Callgrind, as the difference between a run and one twice as long.

| Operation | Before | After | Saved |
| --- | --- | --- | --- |
| One color | 451.9 ns | 188.2 ns | 58.4 % |
| Same, instructions | 5,149 | 2,105 | 59.1 % |

`testEveryChannelKeepsItsPlaceAndRoundsToTheNearestByte` fails when the rounding is left out.

On commit 7cf14a41 with all six pieces of this series applied together, the tests of the root package on Linux: 7,014 run, 2 skipped, 0 failures (debug build). They were not run again after the rebase or on this branch alone.

Not measured: frame time on macOS, energy and memory. The macOS host that calls this code does not build on Linux, so that it runs per frame is read from the source, and no arena scene was profiled. The gain is about 0.26 us for each animated background and frame. These are micro timings, not frame times.

## Confirmation

No unsafe code (`scripts/unsafe-diff.sh` is clean), no comments, no public API change, no new dependencies, no bench or fixture edits.
