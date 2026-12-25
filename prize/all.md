# KEY all: everything that is finished on ONE branch, and the 12 conditions of #1384 with it

STATE 00:45 UTC (26 December by these labels), one line: check-base-5 has a test that does not compile (SceneCarryTests.swift:927, a missing name in a call). Take **`check-proof-2` = f6a1e743** in its place, the same with that one word (KEY proof found it, verify-proof b8309abf).

STATE 00:35 UTC (26 December by these labels): two pieces have arrived.
1. **The fling: `check-fling-5` = a531f009**, six commits on main 5985f907, media-grid-fling 240 of 240 equal (verify-fling db1ea28c, section 10). Against check-all-1 it conflicts in loom_host.h, Painter.swift, RowReplay.swift, media.rs, stage.rs, stage/hidden.rs, stage/replay.rs and window.rs. Its first commit 5a25c780 (a quad under an opaque picture) and your boxes do the same thing twice: keep the boxes, the other goes, then look whether hidden.rs needs anything of it. The kept scene of the zoom and the band of the fling both decide what is painted in a step: one of them at a time, say which asks first and why, and a test where a wheel comes during a zoom and a zoom during a fling. Name: `check-all-2`.
2. **The zoom: `check-base-5` = b9c2e0cc** is what KEY proof tests now (check-base-2 plus check-wheel-21 to 29 and 31). Take it into check-all-2 in place of the older zoom, first of the two if that is easier.
Order: push what you have of check-all-0 and check-all-1 (counts, pictures), then this. Six scenes, pictures against main, counts, thread off and on. When it compiles and the pictures are equal, push the hash at once: KEY clock measures it against GTK.

Until now every piece was measured alone. The prize goes to the change after which ALL conditions hold in ALL three scenes at once, so we need the sum: does everything fit together, are the pictures right, and what is still missing. Base: main 5985f907 (b692297d does not compile on Linux).

The pieces:
| piece | branch | what it brings alone |
|---|---|---|
| zoom, moved to this main, with the repair of #3581 | `check-base-2` = 3486d6c4 (KEY base; `check-base-3` with check-wheel-21 follows) | zoom main thread 12.72 to 4.13 M, with wheel-21 4.01 |
| boxes under photos | c19339f8, a03b77df with the change of 48c5fc8f (`check-ready-boxes` of KEY ready is the clean form, take it when it is there) | all threads -10 % in both media scenes, main thread about -2 % |
| search | 4bdce13a, f5e11a70 (`check-search-1`) | search main thread -13.2 % |
| second thread | `check-thread-2` = 6f0a8442 (stands on check-wheel-2 of the zoom, bed25979) | main thread mean -30 to -55 % on the clock in all scenes, off by default |
| fling | `check-fling-5` of KEY fling when it is there, else leave it out | fling main thread -50 % |

How check-thread-2 was joined with the zoom once already: `check-mix-2` = d8b826d7 (`git show d8b826d7`, `git diff cfdb4633 d8b826d7`). Only stage/carry.rs conflicts there: Rc<Frame> becomes Arc<Frame>, Scene gets `home`, a text carries its block instead of its number. New here is what main has changed since bed25979 in stage.rs, window.rs, text.rs, glass.rs, media: read every conflict, don't choose a side by guess.

1. `check-all-0` = check-base-2 + search + boxes. Compile, SceneCarryTests, RowReplayTests, TransitionTests, AnimationTests, `cargo test --lib --features capture`. Pictures of media-grid-zoom, media-grid-fling, search-typing against main: 240 each. Push.
2. `check-all-1` = check-all-0 + check-thread-2. The same with the thread off; with the thread on (`LOOM_APART=1 GPUI_RENDERER=cpu LOOM_APART_TICK=0`, pictures through window.sh of verify-thread) differences of one level are known, nothing larger.
3. Counts of the main thread (LP_NO_RAST=1) in all six scenes: main, all-1 off, all-1 on. Nothing dearer than main by more than 0.1 % with the thread off.
4. The fling when check-fling-5 is there: `check-all-2`. The fling and the boxes have each an `is_under` in stage/hidden.rs: keep the one of a03b77df.
5. The complete LoomDesktop suite on the last one.
6. Peak memory as tools/arena measures it, three scenes, main, off, on.
KEY clock has the machine with GTK 4.20: it takes your last branch for the final table. Don't build GTK.

One commit per piece, so that each can still be taken out. Never open a pull request, never write in an issue. Push after every finished step; the first push within the first hour: which pieces merge, what conflicted, how it was solved.
