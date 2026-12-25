# KEY rows: a picture fault in main itself, a small repair of its own

Not a prize task and no speed work, so it may be sent now (Loom #3576 bars speed work until the launch, not repairs). It has nothing to do with our zoom: start from main, take none of our branches.

**The fault**, found by KEY all (verify-all, results.md section 5, probe/ProbeTests.swift, probe/main-9-*.png): a zoom that starts while the list scrolls shows tiles that the wheel brings in at their old size. 3 columns, a wheel in every step from step 1, a change to 5 columns in step 6: from step 9 on three tiles are drawn 146 wide in place of 93. Only when rows are reused (`reusesRows`), which is how the app runs.

Save time: read README.md of this folder, then results.md of verify-proof (machine, tools, scripts/, no zoom work is left there) and section 5 of verify-all.

1. Newest upstream main: `git fetch https://github.com/TelegramMessenger/Loom main` (18b6821b or later). Does the probe show it there too? If not, name the commit that repaired it, push that and stop.
2. The cause by a trace, not by a guess. KEY all's reading, not proved: a tile outside the window that is painted ends its motion there (`cull`), a row that is passed over (`isAway` in RowReplay.swift) keeps it.
3. The smallest repair, one implementation for all systems (say so if you see that a system has its own code here). It must not paint rows again that main passes over in a plain scroll: count media-grid-fling and media-grid-zoom before and after, main thread, at most +0.1 %, and compare their 240 pictures.
4. A test in the test class of the rows, the reused way against the painted way, pictures equal in every step: a wheel before, in and after the change, up and down, 3 to 5 and 5 to 3 columns, a change back before the flight ends. It must fail without the repair. Then RowReplayTests, TransitionTests, AnimationTests, MatchedGeometryTests complete, then the complete LoomDesktop suite.
5. Does the app reach it? Look in the public repository TelegramMessenger/telegram-macos, branch loom, for a grid that changes its columns with an animation (shared media), and name file and line. If the app never does that, say it plainly: that decides whether the request is sent now.
6. Look once more for an open issue or request about it in TelegramMessenger/Loom.
7. Code: branch `check-rows-1`, one commit on newest main, author roxyash <47809943+roxyash@users.noreply.github.com>, no mention of tools, no long dash. Results: orphan branch verify-rows, results.md, and texts/rows.md: first line what a person sees wrong in the app on Linux and Windows without it, the cause in two sentences, the architecture in two lines (what is shared, what each system adds), how it was tested, what was not run (macOS, Windows).

Before every push of verify-rows: `git pull --rebase` (READ-FIRST.md may have come from outside, read it then), and look that the push went through. Never open a request, never write in an issue. When the seven points are done, end.
