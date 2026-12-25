# cheap: four small commits for a painted frame of an animated change

Branch `check-cheap-0` = 06d98061 on main ce0d1e34. Ubuntu 24.04 x86_64, 4 cores, Swift 6.2.3 from the Docker image `swift:6.2.3-noble` (/usr copied to /opt/swift), Rust 1.100.0.

## 1. Compile

- 06d98061 compiles: all Swift modules of `Devkit/desktop` with all tests, debug, `swift build --build-tests -Xswiftc -gnone`, no compiler error, no warning in the four changed files. No fix was needed. Linking waits for the Rust host library, which is still being built.

Linked with the host library (Devkit/gpui, release, feature capture, no patch): `Build complete`, 129 s.

## 1b. Suite Devkit/desktop, complete, 06d98061

3542 run, 2 skipped, 0 failed (`scripts/suite.sh ~/r/tree-test/Devkit/desktop desk0 2`, every listed test, two processes side by side, a Release build beside them). Swift Package without PlatformServices, so HostInputTests and LinuxPortalTests are not part of it.

## 1c. Root suite, complete, 06d98061

9923 run, 6 skipped, 0 failed (`scripts/suite.sh ~/r/tree-root root0 3`, every listed test, three processes side by side, a Release build beside them).

## 6. Correctness (check-cheap-1 = check-cheap-0 plus two tests and one simplification)

Read, c7b984c0: `latest` is only filled from `motions[id]` (in `found`) or right after `motions.updateValue` with the same object (in `track`). Every write goes through the property, so `didSet` clears it: `updateValue` in `track`, `removeValue` in `forget`, `motions[id] = nil` in `settle`, the filter in `begin`. There is no other write. A Motion is a class, so a change inside one is seen through `latest` too. For an address that comes back, `latest` answers what `motions[id]` would answer, as before; `motion(of:)` still compares `link` and the host. `covers`, `moves`, `slides`, `play`, `settle`, `canSleepWhenCulled` do not compare the link, on main neither.

Read, c2798858: nothing inside the loop writes `hidden` or a parent, so the answer for one parent holds until the parent changes. The first element without a parent uses the start value true, which is what the empty chain gives.

Read, d369741e: `Value` is an enum with the synthesized ==, `isNull` is true only for `.null`. Same answers.

Read, 06d98061: the short way runs only if the element had no motion and `left` just made one from the look of the same call; only frame and radii of that look are replaced. So each track except centre, size, radii and sides has the target it is aimed at, `aim` starts nothing and gives the target back:
- opacity, border: equal target, only the clamp is left, and it is kept. Turn, border colour: equal target, no clamp.
- fill, also with state colours and hover: `Tone` compares the colour, the colour is the same, the hover curve is not used without a change.
- blur: `Look.blur(e)` on both sides, `out.blur` is only written while it runs. Path: same string, no track. Stroke: same trim, only written while it runs. This holds for svg and path as well, see below.
- sides: made from the size of the place it left, aimed at the new size. Can differ, guard needed. Shadow: nothing moves, but `aim` clamps opacity to 0...1 and the radius to 0 and up. Can differ, guard needed.
- `lands`, `keeps`, `tail`: only used when a target changes. `arrives` is false here, because `left` makes a new motion.
- mask, gradient, keyframes: not tracks, `present` handles them after both ways.
- not covered: a style value that is NaN is unequal to itself and would start a track on the long way.

Tests, added in check-cheap-1 (AnimationTests):
- testAViewThatOnlyMovesLooksTheSameWithAndWithoutARecordedStart: 22 views (plain, theme colours, opacity above 1 and below 0, negative border, round, corners, turned, blur, three shadows, sides, dash, path, svg, gradient, mask, state colours, own animation, colour animation, keyframes), each at rest, hovered, pressed, tracking, window resized, left to right and right to left. One stage takes the short way, one the long way (its start is recorded first), the complete look and the wake time are compared in the first frame and 5 later ones.
- testOnlyViewsUnderShownParentsStartFromTheirLastPlace: views under parents that were hidden and come back, mixed with shown ones.

Mutations on check-cheap-1, class AnimationTests (122 or 123 tests), `scripts/mutate.py`:

| taken out | failing |
|---|---|
| guard shadow | new test |
| guard borderSides | new test |
| clamp of opacity, clamp of border | new test |
| aim of radii (first frame) | new test |
| `kept` only at rest | new test |
| guard pathData | none |
| guard svg | none |
| `didSet` of `motions` | testAnElementAtRestStillMovesAndIsForgottenOnceItIsGone, testNewAndReturningViewsStartInPlace |
| own `hidden` check | testAReturningViewStartsInPlaceInAStructuralUpdate |
| parent `hidden` check, or its answer kept for the next parent | new test, on 06d98061 no test in AnimationTests failed before it |

The guards pathData and svg do nothing for the picture (see above), no test can fail without them. 5bd4de71 on check-cheap-1 takes them out. AnimationTests on it: 123 run, 0 failed.

## 3. Counts, first scene (06d98061 = last)

callgrind 3.22, user instructions of the main thread, M per step, `tools/count.sh main:SCENE main:SCENE:RUN=2 last:SCENE` (RUN=2 only gives the second run its own folder), `scripts/table.py`. All packages have the same marked host library. p99 is the third largest step.

media-grid-zoom, 10 dearest steps of main: [2, 26, 50, 51, 74, 122, 146, 194, 218, 234]

| | mean 240 | 10 dearest | other 230 | p99 | max |
|---|---|---|---|---|---|
| main | 12.716 | 32.337 | 11.863 | 39.859 | 46.510 |
| main again | 12.711 (-0.04 %) | 32.341 (+0.01 %) | 11.858 (-0.05 %) | 39.856 (-0.01 %) | 46.510 (+0.00 %) |
| last | 12.669 (-0.37 %) | 31.531 (-2.49 %) | 11.849 (-0.12 %) | 38.178 (-4.22 %) | 45.082 (-3.07 %) |
