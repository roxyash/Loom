# KEY final: the small pull request, checked on newest main

STATE 14:02 UTC, first thing to do now, before everything else: main moved and the pull request (#3581) has a conflict. `check-cheap-4` = f203fbb9 is the same five commits on main 08f25ffb; the only conflict was in Look.swift (main split `repeats` into `isSimple`, `repeats`, `turnsExactly`).
1. Take f203fbb9 into your debug tree, build incrementally (the host library changed too: Devkit/gpui of the same commit). Push to verify-final as soon as you know if it compiles.
2. AnimationTests, RingTests, LayerStageTests, RowReplayTests, SpinnerTests. Push.
3. The complete Devkit/desktop suite on f203fbb9. Push.
Nothing goes to check-cheap-3 or the pull request from your side, I do that.

Branch `check-cheap-2` = 2b57fd69, five commits on main e1558cb1: the four commits of session cheap (read prize/cheap.md and verify-cheap for the background) and their tests, joined with 29869a96 of main (removeLayerAnimations, `land` and `lands` in Animations.swift). Session cheap counts and compares pictures on the older base, don't repeat that. Here only the joined state is checked, as it will be sent. Use the scripts of verify-cheap (scripts/env.sh, debug.sh, rust.sh, suite.sh).

1. Compile debug with tests, no new warning in the changed files. Then AnimationTests alone, push the result at once.
2. The complete LoomDesktop suite and the complete root suite. A failure: alone twice, then on main. DesktopStageTests.testATurnedPictureAndAFadeReachTheScreen reads real time and is known to fail on a busy machine.
3. By reading and by a test if one is missing: a view with `lands` set (removeLayerAnimations) in the same change in which it only moves. Does the short way of 81034d21 or the remembered motion of 7dc362c0 change what it shows in the next frame? Compare with main.
4. Read the whole diff once more as a strict maintainer: anything that is not needed, a name that misleads, a line that is not covered. Say what you would change, change it only on `check-cheap-3`.
5. scripts/unsafe-diff.sh and every other check that .github/workflows runs on a pull request for these files.
