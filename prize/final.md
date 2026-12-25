# KEY final: the small pull request, checked on newest main

Branch `check-cheap-2` = 2b57fd69, five commits on main e1558cb1: the four commits of session cheap (read prize/cheap.md and verify-cheap for the background) and their tests, joined with 29869a96 of main (removeLayerAnimations, `land` and `lands` in Animations.swift). Session cheap counts and compares pictures on the older base, don't repeat that. Here only the joined state is checked, as it will be sent. Use the scripts of verify-cheap (scripts/env.sh, debug.sh, rust.sh, suite.sh).

1. Compile debug with tests, no new warning in the changed files. Then AnimationTests alone, push the result at once.
2. The complete LoomDesktop suite and the complete root suite. A failure: alone twice, then on main. DesktopStageTests.testATurnedPictureAndAFadeReachTheScreen reads real time and is known to fail on a busy machine.
3. By reading and by a test if one is missing: a view with `lands` set (removeLayerAnimations) in the same change in which it only moves. Does the short way of 81034d21 or the remembered motion of 7dc362c0 change what it shows in the next frame? Compare with main.
4. Read the whole diff once more as a strict maintainer: anything that is not needed, a name that misleads, a line that is not covered. Say what you would change, change it only on `check-cheap-3`.
5. scripts/unsafe-diff.sh and every other check that .github/workflows runs on a pull request for these files.
