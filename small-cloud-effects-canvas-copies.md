# LoomDesktop: copy the canvas of a view only when it changes

## Key change

- A plain view in a calm frame no longer passes through `shaken`, which returned a second copy of the canvas. A frame with a shaking view is not calm.
- The canvas with the blend mode is made only for a view that needs it.
- A text without background figures makes no canvas for them.
- `Canvas.clipping` sets up a rounded clip once instead of capturing the canvas in a closure.

## Reason

`Canvas` holds about 25 numbers, an array and an element, so each copy also counts references. Each plain view made two or three copies that nobody changed.

## Screenshot/video result

Nothing visible changes. 15 documents were drawn by day and by night before and after, and the PNG files are identical. A window with moving voice blobs doesn't repeat from run to run even on main, so it was compared without the blobs.

## Testing

Machine: Intel Xeon 2.60 GHz (4 virtual cores), Ubuntu 24.04, Swift 6.2.4 from the official image, release build. Measured on 39f4beaf, then rebased. Instructions: Callgrind, main thread, `LoomDesktop --bench` with 60 frames plus the bench's own idle frames.

| What | Before | After | Saved |
| --- | --- | --- | --- |
| Copies of the canvas, theme-switch | 574,925 | 256,903 | 55 % |
| Copying and freeing canvases and the shake check, theme-switch | 117 M | 37 M | 68 % |
| Drawing pass (`Painter.paint`), theme-switch | 1,425 M | 1,329 M | 6.7 % |
| Same, chat-glass-chrome | 912 M | 866 M | 5.1 % |
| Same, player-morph-glass | 450 M | 433 M | 3.8 % |
| Everything in the window loop on the main thread, theme-switch | 6,433 M | 6,336 M | 1.5 % |
| Same, chat-glass-chrome | 4,727 M | 4,682 M | 1.0 % |
| One drawing pass, gift-grid-live (bench built without its idle frames) | 5.61 M | 5.42 M | 3.5 % |

`testAShakenPlainViewIsDrawnAside` compares pictures of a plain view during and after a shake. It fails when a shaking frame counts as calm.

`swift test` in `Devkit/desktop` on 6f5daa67 (debug build, Linux): 2061 tests, 0 failures. Main: 2060 tests, 0 failures. The root package is not touched and its tests were not run.

Not shown: a shorter frame time. Two identical builds differed by up to 38 % per ABBA block on this machine, more than this change can save. Not measured: macOS, Windows, energy.

## Confirmation

No unsafe code (`scripts/unsafe-diff.sh` is clean), no comments, no API change, no new dependencies, no bench or fixture edits.
