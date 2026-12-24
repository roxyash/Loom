# LoomDesktop: find a path that is drawn again with a cheaper key

## Key change

`build` in `stage.rs` finds a kept path with a 64-bit key. The key is now made by `mix`, the function that already hashes glass programs, two coordinates at a time, instead of by `DefaultHasher`. The kept path is still compared step by step before it is used.

## Reason

Every filled or stroked path is looked up by its key in every frame, also when nothing about it changed. For a waveform with 60 bars, making the key cost more than the rest of the call.

## Screenshot/video result

Nothing visible changes. 15 documents (nine bench screens or variants of them, two test sheets and four demo screens) were drawn by day and by night before and after, and the PNG files are identical. A window with moving voice blobs doesn't repeat from run to run even on main, so it was compared without the blobs.

## Testing

Machine: Intel Xeon 2.60 GHz (4 virtual cores), Ubuntu 24.04, Swift 6.2.4 from the official image, release build. Measured on 39f4beaf, then rebased. Instructions: Callgrind, main thread, `LoomDesktop --bench` with 60 frames plus the bench's own idle frames. Time: median of five ABBA blocks on one core, a temporary test that strokes ten 60-bar waveforms per frame.

| What | Before | After | Saved |
| --- | --- | --- | --- |
| One repeated waveform stroke, time | 3,006 ns | 1,443 ns | 52 % |
| `loom_path_stroke` in chat-glass-chrome | 73.2 M | 41.2 M | 44 % |
| `loom_path_stroke` in theme-switch | 111.4 M | 77.2 M | 31 % |
| `loom_path_stroke` in stories-collapse | 1,899 M | 1,809 M | 5 % |
| Everything in the window loop on the main thread, chat-glass-chrome | 4,727 M | 4,704 M | 0.5 % |
| Same, theme-switch | 6,433 M | 6,398 M | 0.5 % |
| Same, stories-collapse | 13,815 M | 13,747 M | 0.5 % |

`every_part_of_a_path_changes_its_key` changes every coordinate, the order, the kind of step, the style and the dashes in turn.

`cargo test --release --locked --features capture` in `Devkit/gpui` on 6f5daa67: 507 passed, 0 failed, 5 ignored. Main: 506 passed, 0 failed, 5 ignored.

Not measured: frame time of whole scenes (two identical builds differed by up to 38 % per block on this machine), macOS, Windows, energy.

## Confirmation

No unsafe code (`scripts/unsafe-diff.sh` is clean), no comments, no API change, no new dependencies, no bench or fixture edits.
