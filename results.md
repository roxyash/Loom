# cheap: four small commits for a painted frame of an animated change

Newest first: the end result, then the steps in the order they were done.

## Result: check-cheap-6 (9f24d157, on main ce0d1e34), four commits and one with tests

The same tree as 3a2c01c0 on check-cheap-5 (0 bytes differ). Everything in this section ran on 3a2c01c0. The single commits of check-cheap-6 were not built one by one.

check-cheap-0 is correct in all checks, but it should not go out as it is: its fourth commit makes every ordinary animated frame of media-grid-zoom about 0.19 M dearer (section 4), and its first commit makes media-grid-fling 0.2 % dearer. Both are repaired here. check-cheap-2, 3 and 4 in origin have the same two places (read, not counted).

Changes against check-cheap-0:
- fourth commit: the look of a new motion is passed on in a KeptLook. Frames of a known motion no longer clear and copy a large optional.
- first commit: `moves` asks the dictionary directly, as on main.
- fourth commit: the guards for path and svg are gone, they had no effect on the picture (section 6).

### Text for a pull request

One sentence per commit:
1. A painted element looks up its motion once: the last answer is kept until the table of motions changes.
2. An animated change asks once per parent whether its elements were shown, instead of walking up from each element.
3. An empty style value is found by its case, without comparing whole values.
4. An element that starts to move from its place in the frame before works out its look once and aims only at what can differ, place, size and corners; views with a shadow or with single border sides take the long way.

media-grid-zoom, user instructions of the main thread in M per step, callgrind, mean of two runs each:

| | main | after | |
|---|---|---|---|
| mean of 240 steps | 12.711 | 12.534 | -1.39 % |
| 10 change frames (2, 26 ... 218) | 31.745 | 30.746 | -3.14 % |
| 10 dearest steps of main | 32.328 | 31.322 | -3.11 % |
| p99 (third largest) | 39.847 | 38.079 | -4.44 % |
| max | 46.510 | 44.861 | -3.54 % |

What each commit brings to the 10 change frames (31.74 on main): 1: -0.6 %, 2: -0.7 %, 3: -0.8 %, 4 as repaired: -1.0 %. All are above the limit of 0.5 %, none is left out. 1 to 3 were counted as in check-cheap-0, so with `moves` through the kept answer.

Other scenes, one run against main (second run of main in brackets), mean of 240 steps:

| scene | main | after | |
|---|---|---|---|
| chat-fling-live | 8.226 (8.224) | 8.217 | -0.11 % |
| search-typing | 9.918 (9.916) | 9.902 | -0.16 % |
| chat-stream-burst | 13.278 (13.278) | 13.276 | -0.02 % |
| sticker-grid-fling | 8.378 (8.374) | 8.383 | +0.07 %, 0.005 M, just outside the two runs of main |
| media-grid-fling | 5.243 to 5.257, 6 runs | 5.245, 5.250 | inside the scatter; median of the difference step by step -0.02 % |

p99 and max: search-typing -0.23 % and -0.47 %, chat-fling-live -0.48 % and +0.03 %, the others within 0.1 %; media-grid-fling p99 10.21 and 10.20, main 10.22 to 10.85.

Pictures: six scenes, all 240 steps, byte for byte. Four are equal to main in 240 of 240. In chat-fling-live and sticker-grid-fling main has two series of pictures by itself (see section 5); there the run is equal to the second run of main in 240 of 240.

Tests on 3a2c01c0: Devkit/desktop complete 3544 run, 2 skipped, 0 failed. Root suite: complete on 06d98061 (9923 run, 6 skipped, 0 failed); after that only files in Devkit/desktop changed, and the two root test classes that name that folder were run again (OneImplementationRatchetTests 2, EditorMinimapPortableTests 7, 0 failed).

Not checked: macOS, Windows, Android, wall time, memory. CPU of the other threads. The newer main under check-cheap-4. HostInputTests and LinuxPortalTests (they need PlatformServices). The mutations ran on check-cheap-1, not again on 3a2c01c0.

Branch `check-cheap-0` = 06d98061 on main ce0d1e34. Ubuntu 24.04 x86_64, 4 cores, Swift 6.2.3 from the Docker image `swift:6.2.3-noble` (/usr copied to /opt/swift), Rust 1.100.0.

## 1. Compile

- 06d98061 compiles: all Swift modules of `Devkit/desktop` with all tests, debug, `swift build --build-tests -Xswiftc -gnone`, no compiler error, no warning in the four changed files. No fix was needed. Linking waits for the Rust host library, which is still being built.

Linked with the host library (Devkit/gpui, release, feature capture, no patch): `Build complete`, 129 s.

## 1b. Suite Devkit/desktop, complete, 06d98061

3542 run, 2 skipped, 0 failed (`scripts/suite.sh ~/r/tree-test/Devkit/desktop desk0 2`, every listed test, two processes side by side, a Release build beside them). Swift Package without PlatformServices, so HostInputTests and LinuxPortalTests are not part of it.

check-cheap-1 (938e08b5), complete: 3544 run, 2 skipped, 1 failed (scripts/suite.sh, two processes, next to a Release build and two callgrind runs). The failure is FieldSpellingTests.testVisibleMarksFollowChangesOutsideTheVisibleLines, FieldSpellingTests.swift:159, `["teh", "wrold"]` is not equal to `["wrold"]`. Alone twice: passed twice. On ce0d1e34 alone twice: passed twice. Repeated with four at a time under load (scripts/flaky.sh, 40 runs each): 4 of 40 fail on check-cheap-1, 2 of 40 on ce0d1e34, so main has it as well.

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

## 3. Counts, six scenes (06d98061 = last)

callgrind 3.22, user instructions of the main thread, M per step, `tools/count.sh main:SCENE main:SCENE:RUN=2 last:SCENE` (RUN=2 only gives the second run its own folder), `scripts/table.py`. All packages have the same marked host library. p99 is the third largest step.

media-grid-zoom, 10 dearest steps of main: [2, 26, 50, 51, 74, 122, 146, 194, 218, 234]

| | mean 240 | 10 dearest | other 230 | p99 | max |
|---|---|---|---|---|---|
| main | 12.716 | 32.337 | 11.863 | 39.859 | 46.510 |
| main again | 12.711 (-0.04 %) | 32.341 (+0.01 %) | 11.858 (-0.05 %) | 39.856 (-0.01 %) | 46.510 (+0.00 %) |
| last | 12.669 (-0.37 %) | 31.531 (-2.49 %) | 11.849 (-0.12 %) | 38.178 (-4.22 %) | 45.082 (-3.07 %) |

chat-fling-live, 10 dearest steps of main: [1, 2, 4, 5, 7, 9, 10, 18, 42, 77]

| | mean 240 | 10 dearest | other 230 | p99 | max |
|---|---|---|---|---|---|
| main | 8.226 | 34.595 | 7.079 | 29.282 | 136.598 |
| main again | 8.224 (-0.02 %) | 34.598 (+0.01 %) | 7.077 (-0.03 %) | 29.294 (+0.04 %) | 136.607 (+0.01 %) |
| last | 8.222 (-0.04 %) | 34.576 (-0.06 %) | 7.077 (-0.03 %) | 29.133 (-0.51 %) | 136.625 (+0.02 %) |

media-grid-fling, 10 dearest steps of main: [0, 6, 48, 54, 96, 99, 228, 230, 233, 234]

| | mean 240 | 10 dearest | other 230 | p99 | max |
|---|---|---|---|---|---|
| main | 5.246 | 10.568 | 5.015 | 10.303 | 14.181 |
| main again | 5.251 (+0.08 %) | 10.493 (-0.70 %) | 5.023 (+0.15 %) | 10.219 (-0.82 %) | 14.182 (+0.01 %) |
| last | 5.257 (+0.21 %) | 10.709 (+1.34 %) | 5.020 (+0.11 %) | 11.118 (+7.91 %) | 14.177 (-0.03 %) |

sticker-grid-fling, 10 dearest steps of main: [52, 54, 56, 96, 98, 152, 192, 194, 196, 198]

| | mean 240 | 10 dearest | other 230 | p99 | max |
|---|---|---|---|---|---|
| main | 8.378 | 17.511 | 7.980 | 18.090 | 18.555 |
| main again | 8.374 (-0.04 %) | 17.503 (-0.04 %) | 7.977 (-0.04 %) | 18.084 (-0.03 %) | 18.534 (-0.12 %) |
| last | 8.383 (+0.06 %) | 17.511 (+0.00 %) | 7.986 (+0.07 %) | 18.111 (+0.12 %) | 18.542 (-0.07 %) |

search-typing, 10 dearest steps of main: [0, 10, 60, 70, 90, 130, 140, 170, 190, 200]

| | mean 240 | 10 dearest | other 230 | p99 | max |
|---|---|---|---|---|---|
| main | 9.918 | 44.250 | 8.425 | 45.554 | 51.861 |
| main again | 9.916 (-0.01 %) | 44.246 (-0.01 %) | 8.424 (-0.01 %) | 45.583 (+0.06 %) | 51.842 (-0.04 %) |
| last | 9.905 (-0.12 %) | 44.134 (-0.26 %) | 8.417 (-0.09 %) | 45.438 (-0.25 %) | 51.620 (-0.46 %) |

chat-stream-burst, 10 dearest steps of main: [0, 56, 82, 104, 170, 184, 194, 200, 210, 222]

| | mean 240 | 10 dearest | other 230 | p99 | max |
|---|---|---|---|---|---|
| main | 13.278 | 34.827 | 12.341 | 24.759 | 128.847 |
| main again | 13.278 (-0.00 %) | 34.823 (-0.01 %) | 12.342 (+0.00 %) | 24.751 (-0.03 %) | 128.806 (-0.03 %) |
| last | 13.279 (+0.01 %) | 34.819 (-0.02 %) | 12.343 (+0.01 %) | 24.754 (-0.02 %) | 128.790 (-0.04 %) |

media-grid-fling, repeated (main 5 runs, 06d98061 4 runs):

| | mean 240 | p99 |
|---|---|---|
| main | 5.246, 5.251, 5.249, 5.243, 5.244 | 10.30, 10.22, 10.85, 10.22, 10.22 |
| 06d98061 | 5.257, 5.254, 5.252, 5.252 | 11.12, 10.60, 10.21, 10.21 |

The p99 is scatter: the bench hands over a photo one step earlier or later (its tick moves between neighbouring steps, in main against main as well). The mean is about 0.14 % higher, 7 to 13 thousand instructions a step, just outside the scatter of main. Split of four equal steps by function: `Animations.moves`, `found`, retain and release. The scene has no motions, main asks an empty dictionary, 06d98061 also writes `latest`. Commit 4 of check-cheap-1 leaves early when there are no motions.

## 4. media-grid-zoom after each commit, and a cost in 06d98061 that has to go

Two runs of each package on the otherwise idle machine, three at a time, `scripts/change.py -RUN_11 -RUN_12`. Change frames = steps 2, 26, 50 ... 218. M instructions. one = c7b984c0, two = c2798858, three = d369741e, last = 06d98061, cheap1 = 938e08b5, cheap2 = f38beb01 (check-cheap-5~2).

| run | mean 240 | 10 change frames | p99 | max | tick | stage_frame |
|---|---|---|---|---|---|---|
| main-RUN_11 | 12.706 | 31.739 | 39.841 | 46.501 | 0.282 | 10.750 |
| main-RUN_12 | 12.716 | 31.750 | 39.853 | 46.519 | 0.282 | 10.756 |
| one-RUN_11 | 12.522 | 31.564 | 39.655 | 46.164 | 0.282 | 10.568 |
| one-RUN_12 | 12.522 | 31.555 | 39.650 | 46.179 | 0.282 | 10.570 |
| two-RUN_11 | 12.509 | 31.326 | 39.482 | 45.859 | 0.282 | 10.555 |
| two-RUN_12 | 12.514 | 31.330 | 39.473 | 45.871 | 0.282 | 10.556 |
| three-RUN_11 | 12.472 | 31.057 | 39.005 | 45.673 | 0.282 | 10.519 |
| three-RUN_12 | 12.477 | 31.069 | 39.025 | 45.697 | 0.282 | 10.518 |
| last-RUN_11 | 12.675 | 30.988 | 38.178 | 45.076 | 0.282 | 10.717 |
| last-RUN_12 | 12.665 | 30.984 | 38.171 | 45.082 | 0.282 | 10.712 |
| cheap1-RUN_11 | 12.753 | 31.024 | 38.198 | 45.128 | 0.282 | 10.798 |
| cheap1-RUN_12 | 12.755 | 31.035 | 38.208 | 45.133 | 0.282 | 10.798 |
| cheap2-RUN_11 | 12.516 | 30.747 | 38.063 | 44.879 | 0.282 | 10.560 |
| cheap2-RUN_12 | 12.513 | 30.747 | 38.069 | 44.864 | 0.282 | 10.559 |

The first runs of one, two and three in section 3 of the raw files ran beside a build and are not used.

06d98061 makes the change frames cheaper but every other animated frame about 0.19 M dearer (mean 12.47 to 12.67). Split of equal steps by function (`scripts/split.py`): `let first = known.motion == nil ? model() : nil` is an optional of the large struct Shown, it is cleared and copied (memset, memcpy) in each frame of a motion that is known already. Fix: f38beb01 on check-cheap-5, the look is passed on in a KeptLook, so the optional is one pointer. The same line is in check-cheap-2, 3 and 4 (pushed by somebody else, not touched here), so they have the same cost by reading, not counted.
938e08b5 (no lookup without motions) was a mistake: it costs 0.08 M a step here and media-grid-fling does have motions. It is taken out again on check-cheap-5.

## 5. Pictures

- media-grid-zoom, all 240 steps, `tools/pair.sh media-grid-zoom 2,26,50,51,74,122,146,194,218,234 main main+ last`: main again equal in 240 of 240, 06d98061 equal in 240 of 240, byte for byte. 240 different pictures, 239 painted steps.
- media-grid-fling, search-typing, chat-fling-live, chat-stream-burst, all 240 steps, `tools/pair.sh SCENE - main main+ last`: main again equal in 240 of 240, 06d98061 equal in 240 of 240, byte for byte, in each.
- sticker-grid-fling: two series of pictures exist, main shows both. The second one is the first one step later (239 of 239 steps). 06d98061 gave the second series twice, main gave the first series three times and the second once, and 06d98061 equals that run of main in 240 of 240, byte for byte. So the difference is when the stickers begin, not how they look.
- check-cheap-1 (938e08b5) against main, all six scenes: 240 of 240 equal in five of them in one run each. chat-fling-live: two series exist, they differ in 131 steps by small spots (145 to 357 pixels in the steps looked at), main shows both (main against main again: 109 of 240 equal). Over three rounds of runs every run of main, 06d98061 and check-cheap-1 is byte for byte one of the two.
