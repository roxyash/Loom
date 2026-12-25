# KEY tap: the dearest frame of the zoom inside an app window

STATE 00:45 UTC (26 December by these labels), one line: from check-wheel-29 on the tests do not compile (SceneCarryTests.swift:927, testThePhotosOfAPressedTileThatArriveWhileItFadesAreShown, the name of the case is missing in the call). `check-wheel-32` = 3537696e is check-wheel-31 (= 30 plus one number in a test) with that word. The library and the program are not touched, your packages of 29 and 30 stay good. If you have repaired it yourself already, keep yours.

In a real app window (appbench of KEY apps, zoom with and without a tap) the zoom takes 72 to 77 % off the mean, pictures equal. But its dearest frame is above main: check-wheel-24 has 53.75 M with a tap (main 52.02) and 49.04 without (main 47.52), check-wheel-21 had 53.49 and 45.61. Nobody takes a change that makes the worst frame worse. The aim: **the dearest frame at or below main in both plays**, and p99 not above check-wheel-21 (40.44 and 37.72).

Read first: results.md of verify-apps, the sections on check-wheel-21 and 24, and its scripts for the app window (appbench.py, count, pictures). Take them, write nothing anew. Two readings that you should prove or disprove:
- (b) With a tap the frame AFTER the first change is painted in full (53.7 M) because the photo of the pressed tile asks for it: while a part in place is painted the kept scene is closed, so its missing photo is not noted as awaited. `check-wheel-29` = e952b2bc notes it. Calculated for that frame: about 43 M.
- (a) The first change frame costs 6.0 M more on 24 than on 21, the later ones 1.6 to 2.0. Those 2 are the price of the notes. For the other 4.4 there is a guess: about 150 photos are missing only there, and for each the stage is looked up in a list of all embedded stages (`DesktopStage.holding`). `check-wheel-30` = b521ce4e asks the window instead. If right, that frame falls to about 48 and 45 M. Caution: `embed()` is called only by tests and by the bench, a real app goes through HostProgram.run where the list is empty. So say how much of the 4.4 M is the bench's own.

1. Packages: main bed25979, check-wheel-21 = b51c5128, check-wheel-28 = 1d37845e, check-wheel-29, check-wheel-30. If time is short leave out 28. The libraries of 28 and 30 differ from 29 and 29 only in few files: build in one tree, one after the other.
2. Counts, both plays: mean, median, p95, p99, max, moved, and the table press 1 to 3, change frame, frame after it, next one for the five zooms. Pictures 240 against main for 29 and 30.
3. The change frame of the first zoom (step 36) split by function, check-wheel-21 against 30: where are the 4.4 M, if they are still there? Name file and line.
4. New tests: Rust a_photo_that_is_missing_in_a_part_in_place_is_awaited, Swift testThePhotosOfAPressedTileThatArriveWhileItFadesAreShown (at least 21 moved, calculated 23 with the fix and 19 without): each with and without the fix.
5. `check-change-3` = 457c0a71 (rows ahead of the window are built one frame later) lowers the same change frame in another way: its commit 4abebb47 on top of check-wheel-30 as `check-tap-1`, counted the same way. It moves work into the next frame, so look at both.

Results: verify-tap. Push after every finished step, the first as soon as main and check-wheel-30 are counted. Never open a pull request, never write in an issue.
