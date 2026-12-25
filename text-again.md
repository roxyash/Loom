# LoomDesktop: a painted frame of a motion that is known already no longer clears and copies the look of a new one

Branch `check-ready-again`, one commit (08f72508) on 5985f907. It repairs a cost that #3581 brought in.

## What and why
#3581 made the frame cheaper in which an animated change starts. For that, `Animations` works out the look of a view once when a new motion begins, and keeps it in an optional of the large struct `Shown`. The optional is there in every painted frame of a motion, also when the motion is known already and the look is never used. So every ordinary animated frame cleared and copied the whole struct for nothing.

## How it works
- The look of a new motion is kept behind one reference (`KeptLook`, which `Animations` uses already). For a known motion that is an empty pointer.
- `moves(_:)` asks the table of motions directly, as it did before #3581. The answer that is kept between two questions costs more than it saves there.
- Nothing is drawn or timed in another way.

Shared part: `Animations.swift` of LoomDesktop, the same code for Linux, Windows and LoomDesktop on the Mac. There is no step for a single system. It extends what #3581 added and replaces two lines of it.

## Before and after
User instructions of the main thread, M per step, mean of all 240 steps, callgrind, two plays each. main 2700c9db against the same change on it (226f33dd), counted by verify-base, section 1:

| scene | main | after | |
|---|---|---|---|
| media-grid-zoom, mean | 13.195, 13.196 | 13.069, 13.061 | -1.0 % |
| media-grid-zoom, the 10 frames in which a change starts | 31.145, 31.156 | 30.968, 30.950 | -0.6 % |
| media-grid-zoom, max | 46.20, 46.22 | 45.83, 45.90 | -0.7 % |
| media-grid-fling, mean | 5.315, 5.323 | 5.309, 5.308 | inside or just outside the scatter |

It was not counted alone on 5985f907.

## Tests
- AnimationTests on b692297d: 125 run, 0 failures.
- Pictures of all 240 steps of media-grid-zoom and media-grid-fling, byte for byte equal to main (on 2700c9db): 240 of 240 each.

## Not run
macOS, Windows, a real graphics card, times. The complete LoomDesktop suite did not run on this commit alone.
