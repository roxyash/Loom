# LoomDesktop: give each pass of a backdrop only the numbers it reads

## Key change

A backdrop is drawn in four passes. Each pass got the same 60 numbers, 32 of them the levels of a fading edge. Now the first three get the 12 they read. The last one gets its corners and colors in a binding of its own, and the levels only when there is a fading edge, with a fragment function for that case.

## Reason

GPUI hashes all numbers of an effect several times per frame to find out what changed. In a chat with blurred bars that was 3.7 % of the instructions on the main thread, mostly for levels that no pass read.

## Screenshot/video result

Nothing visible changes. The same 15 documents were drawn by day and by night before and after, one of them a sheet with every backdrop material, opacity, corners and fading edges in both directions. The PNG files are identical.

## Testing

Machine: Intel Xeon 2.60 GHz (4 virtual cores), Ubuntu 24.04, Swift 6.2.4 from the official image, release build. Measured on 39f4beaf, then rebased. Instructions: Callgrind, main thread, `LoomDesktop --bench` with 60 frames plus the bench's own idle frames.

| What | Before | After | Saved |
| --- | --- | --- | --- |
| Numbers sent per backdrop | 240 | 64 (96 with a fading edge) | 73 % |
| `PlacedEffect::content_key` in chat-glass-chrome | 175.6 M | 93.5 M | 47 % |
| `PlacedEffect::content_key` in player-morph-glass | 10.1 M | 5.4 M | 47 % |
| Everything in the window loop on the main thread, chat-glass-chrome | 4,727 M | 4,648 M | 1.7 % |
| Same, player-morph-glass | 2,349 M | 2,340 M | 0.4 % |

`each_pass_gets_only_the_numbers_it_reads` checks the bindings with and without an edge. The existing picture tests cover the blur, the look and both fading edges.

`cargo test --release --locked --features capture` in `Devkit/gpui` on 6f5daa67: 507 passed, 0 failed, 5 ignored. Main: 506 passed, 0 failed, 5 ignored.

Not measured: time. The hashing is inside GPUI and has no timing of its own here, and two identical builds differed by up to 38 % per block in whole scenes. The shader ran with Vulkan (lavapipe) only. It was not run on Metal or Windows, where it should be looked at before a merge.

## Confirmation

No unsafe code (`scripts/unsafe-diff.sh` is clean), no comments, no API change, no new dependencies, no bench or fixture edits.
