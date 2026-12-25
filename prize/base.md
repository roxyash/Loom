# KEY base: the zoom branch on the newest main, and one repair of what already landed

STATE 19:35 UTC, comes before everything below: check-base-1 = ec40a0b7 is there, with five commits of your own for what is new in main: good work, that list was the reason for this task. News:
1. Main is b692297d now, 56 commits after 2700c9db. Finish compile, suites and the two media scenes on 2700c9db first, push them.
2. Then `check-base-2` = the same on b692297d. A merge says three files are in conflict: Painter.swift, Screen.swift, window.rs. Most of it comes from 894f50af (a view that stands still is drawn without the checks of a moving one: isSettled, isAtRest, drawAtRest, drawMoving) and be5ba68b (a blended view no longer switches the short ways off). 894f50af says "a new early exit at the top of drawMoving needs its condition in drawAfresh too": look at every early exit the zoom branch adds. A view that is drawn at rest inside a kept scene must still get its part, its photo and its clip into the scene.
3. For check-base-2 take the newest zoom branch: `check-wheel-20` = dc387e29 once KEY apps has compiled it (verify-apps), else `check-wheel-18` = 6f11c377, which compiles and passes its press tests.
KEY ready brings the small finished pieces (boxes, search, the repair 226f33dd) onto b692297d: when you have the numbers of 226f33dd, push them, KEY ready waits for them and does not count them again.

Two things that belong together, because both touch Animations.swift and Painter.swift.
- Our #3581 (ebdf3cb2) landed in main: four commits that make the frame cheaper in which an animated change starts. The zoom branch stands on bed25979, before them. KEY cheap found afterwards that the fourth one makes every ordinary animated frame about 0.19 M dearer (an optional of the large struct Shown is cleared and copied, verify-cheap d6972a01, section 4) and that `moves` through the kept answer costs a little in the fling.
- `check-again-0` = 226f33dd is main 2700c9db plus the repair of both, one commit. Only read, never compiled.
- `check-wheel-15` = ffe6a0de is the newest zoom branch, on bed25979.
Read results.md of verify-cheap, verify-whole (section 8) and verify-carry first: tools and notes are the same, don't work them out again.

1. `prepare.sh` for main 2700c9db and 226f33dd. Counts of media-grid-zoom and media-grid-fling, main twice, and the pictures of all 240 steps. Expected: zoom mean about 1.1 % less, change frames 0.7 % less, fling inside the scatter. AnimationTests complete. Push.
2. The port: `check-base-1` = check-again-0 with check-wheel-15 brought onto it. A merge says five files are in conflict: Animations.swift, DesktopStage.swift, Look.swift, Painter.swift, window.rs. Look.swift and Animations.swift mostly because #3581 is in main; the others because of newer work (look at 63bb3b2f changed text and pages, 36139f0f replaced screens, fe8d9b96 caches at rest, a166c34e spinner, ced9e011 letters that zoom). Rebase or merge, as you like, but write for each conflict which side was kept and why. Nothing of main may get lost: compare your result with main file by file at the end, every line of main that is gone needs a reason.
   Look for what does not conflict but is new to a kept scene: a view kind, a clock or an effect that came into main since bed25979 and changes the picture between two frames without a change of state. Such a scene must be painted, not moved. List what you looked at.
3. Compile, `cargo test --lib --features capture`, SceneCarryTests, AnimationTests, then the complete LoomDesktop suite; every failure also on main 2700c9db.
4. media-grid-zoom and media-grid-fling, main 2700c9db against check-base-1: pictures of all 240 steps, counts, moved steps, the ten change frames. On bed25979 it was 12.70 to 4.21, change frames 31.75 to 32.35. Wanted: change frames not above main's.
5. search-typing, sticker-grid-fling, chat-fling-live and chat-stream-burst the same way: pictures equal, at most 0.1 % above main.
6. Newer commits come as check-wheel-16 and so on. When a new one is there after step 3, take it over as `check-base-2`.
Not yours: new ideas for the change frames (KEY change), the tests of check-wheel-15 on the old base (KEY apps), times and memory. Never open a pull request.
