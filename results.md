# final: the small pull request on newest main

Branch `check-cheap-2` = 2b57fd69 on main e1558cb1. Ubuntu 24.04 x86_64, 4 cores, Swift 6.2.3 from the Docker image `swift:6.2.3-noble` (/usr copied to /opt/swift; swift.org not tried), Rust 1.100.0.

## 0. check-cheap-4 = f203fbb9 on main 08f25ffb

- Compiles and links in debug with all tests of `Devkit/desktop`, no compiler error, no warning in Animations, BoxLook, Look, Painter and AnimationTests. Host library: Devkit/gpui of f203fbb9, release, feature capture (`scripts/next.sh`).

- AnimationTests 123, LayerStageTests 32, RowReplayTests 34, RingTests 6, SpinnerTests 6: 201 run, 0 failed (`scripts/next.sh`; the root suite of 2b57fd69 had ended before).
- The complete Devkit/desktop suite: 3655 run, 3 skipped, 0 failed (`scripts/suite.sh ~/r/tree-test/Devkit/desktop desk4 3`, a Release build beside it). Skipped: testReadingAHundredRowsIsShort (needs LOOM_BENCH), testTheSettingsScreenOfTelegramOpensThePeerPage (needs a Telegram checkout), testOpenWindowsDrawEveryStep (needs a display).
- `scripts/unsafe-diff.sh 08f25ffb f203fbb9`: exit 0.
- The Linux steps of xplat.yml, job loom-desktop, on a Release package of f203fbb9 (`scripts/package.sh`, `scripts/ci.sh`): package.sh, two pictures without a window, backdrop, ime replay, drop, selection exit 0; the window opens under Xvfb and 878 pixels change after the press (the workflow wants a difference). Not like the workflow: no AVX2 library (LOOM_HOST_AVX2=0), ffmpeg from Ubuntu, Swift from the Docker image.
- Not run here: macOS and Windows, the job rust (a debug `cargo build` of gpui and the media crate, not touched by the diff), the LoomTests part of the root suite on f203fbb9 (it ran on 2b57fd69).
- With 0006 and 0007 on top (the two commits of check-cheap-3, optional): AnimationTests and StopMotionTests, 131 run, 0 failed.

The conflict in Look.swift was also resolved here on its own, before check-cheap-4 was seen: `git diff` between those five commits (`on-08f25ffb/` 0001 to 0005) and f203fbb9 is empty. 0006 and 0007 are the two commits of check-cheap-3 on the same base. `scripts/unsafe-diff.sh 08f25ffb` for all seven: exit 0. Everything below is on e1558cb1.

## 1. Compile

- 2b57fd69 compiles and links in debug with all tests of `Devkit/desktop` (`scripts/debug.sh`, `Build complete`), no compiler error, no warning in Animations, BoxLook, Look, Painter and AnimationTests. The host library is Devkit/gpui of the same commit, release, feature capture, no patch (`scripts/rustplain.sh`).

## 1b. AnimationTests alone, 2b57fd69

123 run, 0 failed, 8.5 s (`scripts/suite.sh ~/r/tree-test/Devkit/desktop anim 1 '^LoomDesktopTests\.AnimationTests/'`). The two new tests are among them and pass (1.78 s and 0.02 s). A debug build of the root suite ran beside it.

## 2a. Suite Devkit/desktop, complete, 2b57fd69

3643 run, 3 skipped, 0 failed (`scripts/suite.sh ~/r/tree-test/Devkit/desktop desk 2`, every listed test, two processes side by side; debug builds ran beside them). testATurnedPictureAndAFadeReachTheScreen passed as well. Swift Package without PlatformServices, so HostInputTests and LinuxPortalTests are not part of it.

## 2b. Root suite, complete, 2b57fd69

10090 run, 6 skipped, 0 failed (`scripts/rootsuite.sh`: every listed test, three processes side by side, builds beside them). Not repeated on f203fbb9.

## 3. removeLayerAnimations (`lands`) and the short way, compared with main

Read. A part that has a motion and is told to land: `known.motion` is there, so `first` is nil and the short way is not taken; the guard makes a new motion at the final place, as on main. A part without a motion: `land` clears its entry in `left`, so nothing starts and the look is the model, as on main. `land` reads `motions` and changes the Motion object itself, so the remembered motion of 7dc362c0 is the same object and shows `lands` too.

Compared. `scripts/LandProbeTests.swift`: 13 views (plain, round, opacity, border, shadow, sides, blur, turned, path, own animation, colour animation, keyframes, changing colour), 13 orders of animated change, plain change, layout, frame and removeLayerAnimations, each once with and once without looking at the parts before the change. Complete look, running flag, covers, moves, slides, displaces and slid of the part and of its neighbour in 6 or more frames. The 4576 lines of main e1558cb1, 2b57fd69 and b203cb1c are the same byte for byte (`cmp`; logs/land-*.txt.gz). Main means the four source files of e1558cb1 in the same tree. Pictures were not compared here.

A test was missing: in StopMotionTests, where `land` is tested, no older test fails when `land` leaves the entry in `left`. Added on check-cheap-3: testAPartThatOnlyMovesInAnAnimatedChangeStandsAtItsPlaceInTheNextFrame (StopMotionTests). It passes on the sources of main and of check-cheap-3, and fails without that line and without `!motion.lands` (logs/landmut.log).

Seen on main, not touched by this branch: when removeLayerAnimations is called after `withAnimation` but before the layout of that change, a part without a motion of its own still animates, because its start is only written down in the layout. Same on both sides.

## 4. Read as a strict maintainer

Changed on check-cheap-3 (8b3cc0b5, two commits on 2b57fd69):
- b203cb1c: in the short way `motion.radii.aim` gets only curve and time. The motion was made in the same call, so `arrives` is false and there is no running start that `keeps` or `tail` could apply to. Same trace as main, AnimationTests 123 run, 0 failed.
- 8b3cc0b5: the test of point 3.

Would change, not done, none is a fault:
- `latest` says little, `lastFound` fits better; `found` also writes it.
- `isParentShown` is about all parents: `areParentsShown`.
- testAViewThatOnlyMovesLooksTheSame...: the view is resized as well.
- 48cf8ad5 touches 24 lines in four files for one idea. If a reviewer wants the request smaller, this is the commit to leave out, provided its measured gain in verify-cheap allows it.

Each source commit alone (7dc362c0, 2975549e, 48cf8ad5, 81034d21; four source files of the commit in the same tree, `scripts/each.sh`): builds, AnimationTests 121 run and StopMotionTests 7 run, 0 failed.

## 5. Unsafe code

- `scripts/unsafe-diff.sh e1558cb1 2b57fd69`: exit 0, no lines.
