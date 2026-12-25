# tap: results, newest first

Machine: Ubuntu 24.04 x86_64, 4 cores, 16 GB. Swift 6.2.3 from the Docker image swift:6.2.3-noble (/usr copied to /opt/swift), Rust 1.100.0. The app window bench and its scripts are the ones of verify-apps (18fd6b1c), unchanged.

## Where this session stopped (25 December, 18:05 UTC)
Ended by READ-FIRST.md on this branch. **Nothing was counted and no picture was compared: there is not one new number about the dearest frame.** No Release package was finished when the order was read, so no count was in its last minutes. The running builds were stopped.

**Proven here**
- The host library with the tick mark and the picture tool builds in Release for main bed25979, check-wheel-21 b51c5128 and check-wheel-30 b521ce4e (each has the symbol loom_flight_mark, logs/build). For check-wheel-30 with the switch of scripts/muttap.py it builds too.
- 4abebb47 applies on b521ce4e without a conflict: `check-tap-1` = 2807ea44. **Not compiled.** It changes no Rust file against b521ce4e.

**Only read, not measured**
- `embed()` is called by no Swift file outside of the tests (git grep on check-tap-1), the bench window of verify-apps calls it itself. So the list `embedded` of check-wheel-21 (DesktopStage.swift:900 and 902) is empty in a real app, and what its lookup costs beyond an empty list is the bench's own. How many of the 4.4 M that is: not known.
- The lookup is in both closures of a photo, `images.host` and `images.hostAwaited` (DesktopStage.swift:515 and 516 on b521ce4e). The second one is asked only for a missing photo while the scene is kept.
- For each missing photo that is asked for, `DesktopStage.awaited` (DesktopStage.swift:1298 on b521ce4e) also builds the key a second time and makes a `Picture` in advance. A real app pays that too. It is a second candidate for a part of the 4.4 M, a guess.

**Open: all five points of tap.md**
1. Packages: none finished. The Swift builds of main, 21 and 30 were stopped in the middle, without an error up to there.
2. Counts and pictures of 21, 28, 29, 30: not run. Whether the dearest frame is at or below main is open, readings (a) and (b) are neither proven nor disproven.
3. The split of step 36: not run.
4. The two new tests: not run. According to work-notes the Swift tests of 29 and 30 do not compile and check-wheel-32 (3537696e) repairs it, not checked here. Take 32 for them.
5. check-tap-1: not compiled, not counted.

**Next step**
Lay the scripts as verify-apps does (~/kit, tools of work-notes, apps/appbench.py). Then scripts/tap1.sh and scripts/all.sh: it counts main and 30 first, then takes their pictures, then 21, check-tap-1, 29, 28. all.sh, tap3.sh, switch.sh, table.py and split.py never ran, tests.sh ran only through its first line. scripts/reap.py is the one of work-notes with other parts kept (steps 5, 6, 7, 53, 54): counted as parts, "step 36" is part 36, that is step 5 of the play. Before tests.sh put tree-test on 3537696e and run muttap.py on it. all.sh and tap3.sh expect the trees tree-w21 and tree-tap1 with marks.sh applied, lib-w21 from marked.sh, and lib-tap1 = the library of 30.
The packages of main and 30 were not ready after 48 minutes, with other builds beside them.

Hashes: main bed25979, check-wheel-21 b51c5128, 28 1d37845e, 29 e952b2bc, 30 b521ce4e, 32 3537696e, check-tap-1 2807ea44, the bench verify-apps 18fd6b1c.

