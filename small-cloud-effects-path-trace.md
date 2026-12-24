# LoomDesktop: trace a whole path straight from its points

## Key change

`Canvas.trace` reads a path that is neither trimmed nor dashed directly from its verbs and points. Trimmed and dashed paths go the same way as before.

## Reason

Each step of a path went through a closure with a slice of the points, which counts references twice per step. Waveforms and icons are traced again in every frame that draws them.

## Screenshot/video result

Nothing visible changes. 15 documents were drawn by day and by night before and after, and the PNG files are identical. A window with moving voice blobs doesn't repeat from run to run even on main, so it was compared without the blobs.

## Testing

Machine: Intel Xeon 2.60 GHz (4 virtual cores), Ubuntu 24.04, Swift 6.2.4 from the official image, release build. Measured on 39f4beaf, then rebased. Instructions: Callgrind, main thread, `LoomDesktop --bench` with 60 frames plus the bench's own idle frames.

| What | Before | After | Saved |
| --- | --- | --- | --- |
| Tracing the paths of `Path` views, theme-switch | 53.5 M | 22.7 M | 58 % |
| Same, chat-glass-chrome | 56.1 M | 23.8 M | 58 % |
| Drawing `Path` views (`Painter.path`), theme-switch | 148.7 M | 117.7 M | 21 % |
| Same, chat-glass-chrome | 161.7 M | 129.2 M | 20 % |
| Drawing pass (`Painter.paint`), chat-glass-chrome | 912 M | 880 M | 3.6 % |
| Same, theme-switch | 1,425 M | 1,394 M | 2.1 % |
| Everything in the window loop on the main thread, chat-glass-chrome | 4,727 M | 4,698 M | 0.6 % |

`testEveryKindOfStepOfALaterPathIsTracedFromItsOwnPoints` draws the second path of a drawing with a quadratic curve, a close and a line after it, and compares it with the same shape in cubic curves. Reading from the first path's points makes the drawing tests fail.

`swift test` in `Devkit/desktop` on 6f5daa67 (debug build, Linux): 2061 tests, 0 failures. Main: 2060 tests, 0 failures. The root package is not touched and its tests were not run.

Not shown: a shorter frame time. Two identical builds differed by up to 38 % per ABBA block on this machine, more than this change can save. Not measured: macOS, Windows, energy.

## Confirmation

No unsafe code (`scripts/unsafe-diff.sh` is clean), no comments, no API change, no new dependencies, no bench or fixture edits.
