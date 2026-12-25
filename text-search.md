# LoomDesktop: rows and containers are reused while a transition runs

Branch `check-ready-search`, two commits on 5985f907: the change and its tests.

## What and why
The painter has short ways: a view that stands still is drawn without the checks of a moving one, a plain container is skipped, a row out of sight is left out. A running transition switched the first two off for the whole window, and kept a row out of sight in the work as soon as the transition was in it. In a list that is filtered while you type, rows come and go with a transition, so many frames lost their short ways.

Now only what the transition touches takes the long way.

## How it works
- A view takes the long way when the transition gives it a pose of its own (place, scale or opacity). The question is in `isAtRest`, which both short ways ask, so `drawAfresh` and `drawMoving` stay in step.
- A container takes the long way when a view leaves as the last one in it, because that view is drawn after the children.
- A row out of sight without anything animated in it is left out at once. One with a transition in it is left out too, unless a view in it is shifted, hosts a view that leaves, or all growth in the row together is more than 16 points. Such a view could reach the window.
- Whether a transition runs at all is asked once per frame, so a frame without one only pays for looking at a flag.

Shared part: `Painter.swift`, `RowReplay.swift` and `Transitions.swift` of LoomDesktop, the same code for Linux, Windows and LoomDesktop on the Mac. There is no step for a single system. It extends the short ways of 894f50af and be5ba68b and replaces the rule that one transition turns them off everywhere.

## Before and after
User instructions of the main thread, M per step, mean of all 240 steps, callgrind with the software driver not drawing. main is b692297d with the one line of 5985f907, after is 7893d198.

| scene | plays | main | after | |
|---|---|---|---|---|
| search-typing | 1 | 9.816 | 8.518 | **-13.2 %** |
| search-typing, p99 | 1 | 45.59 | 44.06 | -3.4 % |
| media-grid-zoom | 3 and 2 | 13.125 | 13.103 | -0.17 % |
| media-grid-fling | 6 and 6 | 5.151 | 5.153 | +0.03 %, inside the scatter (5.142 to 5.166 on main) |
| chat-fling-live | 2 and 1 | 8.109 | 8.106 | -0.03 % |
| sticker-grid-fling | 2 and 1 | 8.223 | 8.221 | -0.02 % |

In media-grid-fling photos come from another thread, which moves the whole step. The painter alone is steady there: 2.791 to 2.781 M, 0.34 % less.

The time of all threads per step does not show the gain with a software driver: in ten plays in turns main against itself is as far apart as main against the change. The frame on the main thread was 13 % shorter (1.95 to 1.66 ms, an older state of the same change on 56fd92cd).

## Tests
- New: transitions in a scroll view, inside rows, from a row outside the window into it, under a clipped, blended, faded and scaled parent, under a sticky header, in a strip above a list, and a matched view inside a block that fades in. Each compares the picture with one that is painted without any short way.
- RowReplayTests 41, TransitionTests 38, MatchedGeometryTests 24, RestingPaintTests 8: 0 failures on b692297d.
- Complete LoomDesktop suite on b4c0e82a: 313 classes, 3874 tests, 2 classes with failures. HeldCursorTests fails on main too, ScenePhysicsTests failed once beside a running build and passes alone.
- Each guard was taken out once, every time at least one test fails.
- Pictures of all 240 steps, byte for byte equal to main: media-grid-zoom, media-grid-fling, chat-fling-live, sticker-grid-fling, search-typing and chat-stream-burst, 240 of 240 each.

## Not run
macOS, Windows, a real graphics card, peak memory of this change alone. The complete suite on 5985f907. After the complete suite `isAway` got a shorter way for a row without anything animated; the four classes above ran after that.
