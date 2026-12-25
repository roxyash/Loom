# LoomDesktop: rows and containers are reused while a transition runs

Branch `check-ready-search`, two commits on 5985f907: the change and its tests.

## What and why
The painter has short ways: a view that stands still is drawn without the checks of a moving one, a plain container is skipped, a row out of sight is left out. A running transition switched the first two off for the whole window, and kept a row out of sight in the work as soon as the transition was in it. In a list that is filtered while you type, rows come and go with a transition, so many frames lost their short ways.

Now only what the transition touches takes the long way.

## How it works
- A view takes the long way when the transition gives it a pose of its own (place, scale or opacity). The question is in `isAtRest`, which both short ways ask, so `drawAfresh` and `drawMoving` stay in step.
- A container takes the long way when a view leaves as the last one in it, because that view is drawn after the children.
- A row out of sight is left out also with a transition in it, unless a view in it is shifted, hosts a view that leaves, or all growth in the row together is more than 16 points. Such a view could reach the window.
- Whether a transition runs at all is asked once per frame, so a frame without one only pays for looking at a flag.

Shared part: `Painter.swift`, `RowReplay.swift` and `Transitions.swift` of LoomDesktop, the same code for Linux, Windows and LoomDesktop on the Mac. There is no step for a single system. It extends the short ways of 894f50af and be5ba68b and replaces the rule that one transition turns them off everywhere.

## Before and after
@SEARCH@

The time of all threads per step does not show the gain with a software driver: in ten plays in turns main against itself is as far apart as main against the change. The frame on the main thread was 13 % shorter (1.95 to 1.66 ms, an older state of the same change on 56fd92cd).

## Tests
- New: transitions in a scroll view, inside rows, from a row outside the window into it, under a clipped, blended, faded and scaled parent, under a sticky header, in a strip above a list, and a matched view inside a block that fades in. Each compares the picture with one that is painted without any short way.
- RowReplayTests 41, TransitionTests 38, MatchedGeometryTests 24, RestingPaintTests 8: 0 failures on b692297d.
- Complete LoomDesktop suite on b4c0e82a: 313 classes, 3874 tests, 2 classes with failures. HeldCursorTests fails on main too, ScenePhysicsTests failed once beside a running build and passes alone.
- Each guard was taken out once, every time at least one test fails.
- Pictures of all 240 steps, byte for byte equal to main: @SEARCHPICS@.

## Not run
macOS, Windows, a real graphics card, peak memory of this change alone. The complete suite on 5985f907.
