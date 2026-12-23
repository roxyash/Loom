# LoomCore: move the instances of a MetalView row by row, without copying them on every frame

## Key change

`LoomInstanceMotion.step` passes each row of values and speeds to a small function once, instead of indexing nested arrays of the class for every number. A timed curve no longer keeps a copy of all rows to work out the speed.

## Reason

While the instances of `MetalView(instances:)` move, this runs on every frame for 11 numbers of each instance. Each number went through several nested array lookups, and with a timed curve the kept copy made every row be allocated again. LoomUI and LoomDesktop share this code.

## Screenshot/video result

Nothing visible changes. All shown values are bit for bit the same over 400 frames with repeated changes of target, for a spring and a timed curve.

## Testing

Machine: Intel Xeon 2.10 GHz (4 cores), Ubuntu 24.04, Swift 6.2.3 from the official image, release build. Measured on commit 7cf14a41 and then rebased on a newer main that does not touch these files. Method: a small driver that is not committed calls the function with made-up data. Time is the median of five ABBA blocks pinned to one core. Instructions come from Callgrind, as the difference between a run and one twice as long.

| Operation | Before | After | Saved |
| --- | --- | --- | --- |
| Frame of 120 instances, timed curve | 63.8 us | 17.3 us | 72.7 % |
| Same, instructions | 567,919 | 143,650 | 74.7 % |
| Frame of 120 instances, spring | 20.0 us | 14.0 us | 29.9 % |
| Same, instructions | 183,748 | 126,012 | 31.4 % |

The numbers include a change of target every 15 frames, which is not changed. Two new tests compare every field of a spring with the plain formula and check the speed that a timed curve hands to a spring. They fail when a row or a speed is mixed up.

On commit 7cf14a41 with all six pieces of this series applied together, the tests of the root package on Linux: 7,014 run, 2 skipped, 0 failures (debug build). They were not run again after the rebase or on this branch alone.

Not measured: whole frames of LoomUI or LoomDesktop. No arena scene uses instances. What runs it is a change of the list of a `MetalView(instances:)` with an animation. The tests of `Devkit/desktop` were not run, since that package is not touched. These are micro timings, not frame times.

## Confirmation

No unsafe code (`scripts/unsafe-diff.sh` is clean), no comments, no public API change, no new dependencies, no bench or fixture edits.
