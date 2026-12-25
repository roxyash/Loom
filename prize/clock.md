# KEY clock: where the TIME of the main thread goes, not the instructions

STATE 21:00 UTC, comes before everything below. GTK plays and two packages are built: good. The zoom has moved on while you were building:
- `check-wheel-21` = b51c5128 replaces check-wheel-10: 4.01 M per step against main's 12.72, and for the first time the change frames (31.01 / 31.77), p99 (38.00 / 39.87) and max (44.94 / 46.57) are below main's (verify-whole a17c4d64). It is through all tests.
- `check-mix-1` = cfdb4633 replaces check-mix-0: check-wheel-21 plus the two box commits and the rule for a photo that finds no place in the atlas. Never compiled, smallest fix if needed.
Order:
1. The first table NOW, with what is built: main and check-wheel-10 against GTK 4.20 in media-grid-zoom, two rounds are enough. Push it: nobody has seen a zoom clock since check-wheel-6 (main mean 2.42 of GTK, p99 1.87, all threads 1.09).
2. Build check-mix-1 instead of check-mix-0, beside fling and search. Then the complete table of step 2 with 5 rounds: zoom = main and check-mix-1, fling = main and 5713b46a, search = main and e31b8079. For each of the 12 conditions: met or not, and by how much it misses.
3. Then the split of the time (step 3 of the task), fling first. That is still the main question: 0.50 of the instructions but 0.74 of the time.

STATE 18:45 UTC, comes before everything below: one more side for the zoom, and it may be the one that decides. KEY boxes found that a box under an opaque photo that is not drawn takes 10.2 % off ALL threads in media-grid-zoom and 10.6 % in media-grid-fling (verify-boxes 732d89ed, section 5, instructions with the software driver drawing), nearly all of it in the driver's threads. verify-gtk has the zoom at 1.10 of GTK in all threads, so this could bring it under 1.00.
`check-mix-0` = b6c3ad99 is the zoom candidate check-wheel-16 (06ad1ba8, compiled and tested by KEY apps) plus the two box commits, joined without a conflict, never compiled.
1. Build it as a fourth package. Pictures of all 240 steps of media-grid-zoom against main first: wanted 240 equal.
2. In step 2 of the task the zoom has three sides: main, check-wheel-10 (c888aafc) and check-mix-0, all against GTK 4.20. Say for each condition of the issue (frame time = processor time of all threads per frame, its p99, main thread mean, peak memory) whether check-mix-0 meets it.
3. The fling candidate 5713b46a hides boxes under photos already (its own `is_under` in stage/hidden.rs), nothing to add there. Say what its all-thread number is against main.

Why: verify-gtk cb1f2903 measured the candidates against GTK 4.20 on the clock. In the zoom the time follows the instructions (check-wheel-6: 0.64 of main in instructions, 0.61 in time). In the fling it does not: check-fling-4 at 17a7a1e3 has 0.50 of main's user instructions (5.244 to 2.642 M per step) but 0.74 of its time (2.51 to 1.90 ms, GTK 1.36, ratio 1.40). In the search 0.88 of the instructions, 0.93 of the time (3.32 to 3.10 ms, GTK 2.38, ratio 1.31). So about 1.3 ms per step of the fling are something that callgrind with LP_NO_RAST=1 does not see: the kernel, page faults, copies of photos into textures, cache misses, the part of the driver that runs on the main thread, waking up from sleep. Whoever finds this part can close the fling. All our estimates were made with instructions, they are too kind there.

Everything is set up in verify-gtk (scripts/setup.md, build.sh, gtk420.sh, rounds.py, table.py): take it, don't write it anew. Cores 2 and 3 for the program, nothing else running while a clock runs.

1. Packages: main bed25979, fling 5713b46a (check-fling-4, newer than the measured one), zoom c888aafc (check-wheel-10, 4.21 against 12.70 M), search e31b8079 (check-search-1, on 7b555569). GTK 4.20 as in verify-gtk. Push as soon as they are built.
2. The table of verify-gtk again with these, 5 rounds in turns: main thread mean, median, p95, p99, all threads, peak memory, each against GTK. Push.
3. The split of the main thread's time per step, for main, the candidate and GTK, media-grid-fling first:
   a. user and system time (getrusage RUSAGE_THREAD at the marks of a step, or /proc/self/task/TID/stat over the whole run), minor page faults and voluntary switches per step;
   b. system calls of the main thread by name, count and time (strace -c -f in a run of its own, never beside a clock);
   c. `perf record -g` with kernel symbols if the machine lets you (root, kernel.perf_event_paranoid=-1); if hardware counters are missing take cpu-clock. Per part of a step: Swift paint, GPUI scene, wgpu encoding, queue submit and present, the driver on the main thread, copies of photos into textures, malloc and free, kernel. The same table for GTK, so that both can be read side by side;
   d. if there are hardware counters: instructions per cycle and cache misses for each part. Without them `valgrind --tool=callgrind --cache-sim=yes` for five steps.
4. From this one list, largest first: what LoomDesktop pays per step in the fling that GTK does not, in ms, with file and line, and for each an idea how to get rid of it without changing a pixel. Mark what belongs to the bench or to the software driver: nobody can win that, but it has to be known (the driver's work on the main thread is in GTK's number too).
5. The largest one that is ours: build the smallest experiment on `check-clock-1`, clock and pictures of all 240 steps. One idea per commit.
6. Then the same split for the search (3.10 against 2.38 ms) and for the painted steps of the zoom.
Not yours: fewer instructions in Swift paint (KEY fling and KEY search did that), the second thread (KEY thread), the change frames (KEY change). Never open a pull request.
