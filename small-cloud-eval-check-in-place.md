# Check which expressions a change touches without copying them

Branch: `small-cloud-eval-check-in-place`

## Key change

`affected`, `localAffected` and `localPatchMatches` take the index of an expression and read it where it is stored. They used to get a full copy of the `Expr`.

## Reason

For every dynamic property of every visited view, `updateProps` first asks whether the change touches its expression. Most of the time it does not: in 240 frames of chat-albums-loading about 42 000 expressions are checked and about 1 900 are evaluated. Each check copied the whole `Expr` with a retain and a release for its code, its fused code, its dependencies and its fast path. #2749 remembers the answer for patches with the same fields, and the copy was still made before that lookup.

## Screenshot/video result

Nothing visible changes. The key, frame, text, opacity and tap action of every view, and the number of evaluations, are equal before and after in all 34 scenes over 240 frames each.

## Testing

Machine: 4 virtual cores of an Intel Xeon, Ubuntu 24.04, Swift 6.2.3 from the official `swift:6.2.3-noble` image, Release builds. Base commit for the numbers: `08c8b1a7`.

- **Eval and layout pass:** the 34 scenes of `Benchmarks/LoomLayoutBench`, 240 frames each, played through `LoomLayoutSession.layout` with a simple text measurer by a small program that is not part of this change. Wheel, hover, state changes and list operations are played, presses and drags are not. Instructions from Callgrind. Time is the median of five ABBA blocks on one core, each slot the median of nine runs, for all 240 frames together.
- **Real bench, before the change only:** `LoomDesktop --bench chat-albums-loading --frames 60` under Callgrind at `4023ab5b` makes 9 517 of these copies in `updateProps`. Making and destroying them is 2.6 M of its 11.9 M instructions.

| What | Before | After | Saved |
|---|---:|---:|---:|
| `updateProps` with callees, chat-albums-loading | 34.80 M | 22.91 M | 34.2 % |
| `updateProps` with callees, voice-playback | 70.69 M | 55.05 M | 22.1 % |
| `updateProps` with callees, stories-collapse | 55.09 M | 49.02 M | 11.0 % |
| Whole pass, chat-albums-loading | 102.39 M | 89.93 M | 12.2 % |
| Whole pass, voice-playback | 162.62 M | 145.36 M | 10.6 % |
| Whole pass, stories-collapse | 129.30 M | 122.79 M | 5.0 % |
| Pass time, chat-albums-loading | 9.743 ms | 8.596 ms | 11.8 % |
| Pass time, voice-playback | 16.304 ms | 14.723 ms | 9.7 % |
| Pass time, stories-collapse | 13.922 ms | 13.457 ms | 3.3 % |

No scene needs more instructions. The base against itself moved by 0.0 % in time. This is the time of evaluation and layout, not frame time. Painting is most of a frame. Frame time was not measured. The real bench was not measured after the change, and no pictures were compared for this exact version.

Tests ran on `08c8b1a7`, the branch was then moved to `fac66973` without conflicts. Root package `swift test`: 7110 tests, 2 skipped, 0 failures. `Devkit/desktop` `swift test`, with the three `small-cloud-eval` branches together on `08c8b1a7`: 1923 tests, 0 failures. New `RowPatchReadsTests`: a patched row shows the same texts as a fresh one, and a patch evaluates only the expressions that read its fields. Both fail when the check reads the wrong expression.

## Confirmation

- [x] No unsafe code, comments in code, new dependencies or unbounded caches. `scripts/unsafe-diff.sh` is clean.
- [x] No API change, no bench or fixture edits.
