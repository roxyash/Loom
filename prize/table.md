# KEY table: the 12 conditions with everything we have, against GTK 4.20

This is the one number the owner waits for. Only this, no analysis beside it. KEY clock made the first table with check-mix-2 (verify-clock, results.md section 5): 9 of 12 with the second thread on. Not met: the main thread in the fling (1.01, in eight later rounds 1.18 and 1.20, so read 1.0 to 1.2), the time of all threads in the zoom, mean 1.16 and p99 1.19. check-mix-2 had none of the fling work. This one has.

Take everything from verify-clock: scripts/setup.md first (machine, GTK 4.20, the meter), then scripts/library.sh, sides.sh, rounds.py, clean.py, mix.sh, gtk420.sh. Don't write them again.

**Packages, all in Release, built side by side as far as memory allows:**
1. `main` = 5985f907.
2. `all` = `ce84d264` (in the history of check-all-2): zoom, search, boxes, second thread, fling.
3. `allw` = the same package with the Swift program built again after one throwaway change in the bench: the photo worker, worker/proposal.swift of verify-pixels, section 4 there (`resized` from the mapped file into uninitialized memory, 528 of 528 pictures the same). It is code of the bench, so its numbers stand in columns of their own and are never mixed with the others.
4. GTK 4.20 as in verify-clock.
Push a line as soon as the packages play. If main costs you more than it helps, leave it out of the first rounds: `all` against GTK comes first.

**Pictures before the clock:** `all` with the thread off and on against main, media-grid-zoom and media-grid-fling, 240 steps. A side with a wrong picture has no number.

**The clock**, nothing else running, no build beside it, a round only counts if no play lost 1 % or more to the host (clean.py):
1. media-grid-fling and media-grid-zoom, 8 rounds in turns: `all` thread on, `allw` thread on, `all` thread off, GTK. Thread on = `env LOOM_APART=1 GPUI_RENDERER=cpu LOOM_APART_TICK=0`. Push it at once.
2. search-typing, the same sides, 5 rounds. Push.
3. main in the three scenes, 5 rounds with GTK in turns, if it was not in.

**The table on top of results.md:** 3 scenes x (frame time all threads mean, p99, main thread mean, peak memory), each as a share of GTK, the median of the rounds and the smallest and largest round. A condition is met when the median is at or below 1.00, and say for each how many of the rounds are. Below it for `all` thread on, `allw` thread on, `all` thread off, main. Then two sentences: which of the 12 are not met and by how many ms per step.

If one of the three open ones is still open: the time by thread of `allw` on against GTK in the zoom (driver, painting thread, photo worker, main), and the main thread split of the fling (split.py), one table each. Then end.

Before every push: `git pull --rebase` and look whether READ-FIRST.md has come or changed, it comes from outside; read it then. Look that the push went through. Never open a request, never write in an issue.
