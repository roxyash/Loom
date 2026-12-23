# LoomUI: find the distance field of a path glass without writing its key as text

## Key change

`MetalGlassFieldPlan.cacheKey` is a small hashable struct of the numbers it was printing into a string. The dictionary of kept fields in `MetalGlass.swift` takes that type.

## Reason

A glass with a path shape looks up its distance field on every draw, and each member of a joined group does too. The key was a string with about ten decimals written out each time, which cost more than the lookup itself.

## Screenshot/video result

Nothing visible changes. The driver finds the same entry for six shapes before and after. A new test changes every part of the key in turn. The one difference: `0` and `-0` now count as the same number, and they describe the same field.

## Testing

Machine: Intel Xeon 2.10 GHz (4 cores), Ubuntu 24.04, Swift 6.2.3 from the official image, release build. Measured on commit 7cf14a41 and then rebased on a newer main that does not touch these files. Method: a small driver that is not committed calls the function with made-up data. Time is the median of five ABBA blocks pinned to one core. Instructions come from Callgrind, as the difference between a run and one twice as long.

| Operation | Before | After | Saved |
| --- | --- | --- | --- |
| Key and lookup, distances given | 3,584 ns | 131 ns | 96.4 % |
| Same, instructions | 36,591 | 1,335 | 96.4 % |
| Key and lookup, default distances | 3,708 ns | 191 ns | 94.9 % |
| Same, instructions | 37,720 | 2,072 | 94.5 % |

`testEveryPartOfTheKeyTellsFieldsApart` fails when a part is left out of the key (checked for the distances).

On commit 7cf14a41 with all six pieces of this series applied together, the tests of the root package on Linux: 7,014 run, 2 skipped, 0 failures (debug build). They were not run again after the rebase or on this branch alone.

Not measured: frame time on macOS, energy and memory. The macOS host that calls this code does not build on Linux, so that it runs per frame is read from the source, and no arena scene was profiled. These are micro timings, not frame times.

## Confirmation

No unsafe code (`scripts/unsafe-diff.sh` is clean), no comments, no public API change, no new dependencies, no bench or fixture edits.

The one changed line in `Sources/LoomUI/MetalGlass.swift` (the type of `fields`) is only compiled on macOS and was not built here. It needs a macOS build before it is merged.
