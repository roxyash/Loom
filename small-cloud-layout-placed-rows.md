# LoomCore: note the places of visible rows without a filter pass and an access check per row

Branch: `small-cloud-layout-placed-rows`

## Key change

`recordPlacedRows` fills a local array that is swapped out of the session, and empties it at once when no hidden page is held. 

## Reason

After every layout pass the session notes where the built rows are. It first ran a stable partition over the old list, although without held pages every entry goes, and then appended to a property of the class, with an exclusivity check and a uniqueness check for each row.

## Screenshot/video result

Nothing visible changes. Checked: 12 `--shot` pictures of LoomDesktop are the same bytes before and after, and the frame, scroll offset, content size and row offsets of every view are equal in all 35 bench scenes over 240 frames each.

## Testing

Machine: 4 core Intel Xeon at 2.10 GHz (virtual), Ubuntu 24.04, Swift 6.2.3 from the official `swift:6.2.3-noble` image. Base commits: `20c3db22` for the real bench, `ca4b7c23` for the layout pass. The branch itself sits on `32a08a7c`.

Release builds of both sides. Two measurements:

- **Real bench:** `LoomDesktop --bench window-resize --frames 60` under Callgrind, instructions inside `Bench.frame` only (400 frames, with the still ones after the script).
- **Layout pass:** all 35 scenes of `Benchmarks/LoomLayoutBench`, played for 60 frames through `LoomLayoutSession.layout` alone with a simple text measurer, by a small program that is not part of this change. Instructions from Callgrind, time as the median of five ABBA blocks on one core (each slot is the median of seven runs of 600 frames).

"Own" is the work of a function with the runtime calls it makes itself (retain, release, copies, access checks), without the Loom functions below it.

| What | Before | After | Saved |
|---|---:|---:|---:|
| Real bench, `recordPlacedRows` | 14.41 M | 9.44 M | 34.5 % |
| Real bench, all frames with painting | 1456.5 M | 1453.0 M | 0.24 % |
| 35 scenes, `recordPlacedRows` | 74.45 M | 56.93 M | 23.5 % |
| 35 scenes, whole layout pass | 1250.6 M | 1233.5 M | 1.4 % (0.2 to 3.7 % per scene, none got slower) |
| Layout pass time, chatlist-live | 32.8 µs | 31.0 µs | 6.0 % |
| Layout pass time, modal-over-list | 41.8 µs | 40.6 µs | 6.8 % |

An A against A control on this machine moved by up to 4 % in either direction, so differences of that size in time mean nothing. The saving in time is the median over the five blocks. This is the time of the layout pass, not frame time, which was not measured.

Tests: `testRowsOfAHeldPageAndOfTheShownPageStayInPlaceThroughSeveralChanges` inserts rows above the view several times, with and without a held page, and checks that both pages keep their place. It fails when the rows of a held page are forgotten. LoomTests with only this commit on `ca4b7c23`: 3,312 tests, 2 skipped, 0 failures. All five small-cloud-layout branches together: the other root test targets on `ca4b7c23` 3,791 tests, 0 failures; Devkit/desktop on `66c24c56` with a software GPU 1,895 tests, 0 failures.

## Confirmation

- [x] No unsafe code, `scripts/unsafe-diff.sh` is clean.
- [x] No comments in code, no new dependency, no public API change, no bench or fixture edit.
- [x] Only LoomCore changes. Core Animation, GPUI on macOS and Windows were not run.
