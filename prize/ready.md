# KEY ready: the small finished pieces of #1384 as clean branches on the newest main, and all of them together

STATE 00:35 UTC (26 December by these labels), one line for `check-ready-sweep`: KEY fling has half of it already, 6909aa97 on `check-fling-5` ("A kept picture is marked without its variants, one that is put away is only counted", `is_put_away`, two tests, 911 library tests pass). Start from this commit alone, cherry-picked onto 5985f907. It still touches every picture to count `idle`. So the question that is left: is it worth not to visit them at all (a list of those that are awake, `idle` as the number of the sweep in which it was last painted)? Decide by the run with 2,000 opened pictures. If the commit alone already takes most of it, it is the request as it stands.

STATE 00:15 UTC (26 December by these labels), on b1268d89: pictures equal in all scenes, very good. After the counts and the texts one more small piece, found by KEY clock (verify-clock, section 4): **`media::sweep` walks over every picture the document ever opened, in every frame** (Devkit/gpui/src/desktop/media.rs, `retire_idle` line 775 and `shrink_unseen` line 808 of 5985f907). In a resting step of the fling these two are the largest misses after memcpy, 847 and 311 cache lines of 13,412, and in an app that runs all day the list only grows.
Branch `check-ready-sweep` on 5985f907:
1. Which pictures can the walk not change any more? By reading: not painted since the last sweep, `prepared` empty, `idle` past PREPARED_IDLE_SWEEPS and past what `read_unseen` and `fit` still do with it, nothing soft or a texture to retire. Note that `idle` also orders the pictures in `shrink_unseen` and that a picture of a closed pane is treated in another way (`panes::is_open`). A list of the pictures that are still awake (added when painted, opened, filled by `apply`, or when their pane closes) and a sum of the bytes that is kept up to date in place of the walk of `shrink_unseen`. If keeping the sum right in all places costs more than ten lines, leave `shrink_unseen` as it is, but let it walk only when something changed.
2. A test that a picture that rests is not visited, and the tests that exist for retire_idle, shrink_unseen and closed panes unchanged. One test with random paint, close, idle and memory limits, old way against new way, same retired pictures in the same frame.
3. Count: the six scenes; and one run where 2,000 pictures were opened and 20 are shown, instructions of a resting step before and after. If the six scenes win less than 0.3 % and the long run is not clearly better, say so and leave it.
One commit, one page of text like the others.

STATE 21:30 UTC, comes before everything below:
- You found it yourself: 5985f907 instead of b692297d is right everywhere, also as the base of the branches (then the throwaway line is not needed any more).
- The gain of the search on the newer main is known (verify-search 1df7013e, section F): search-typing 9.817 to 8.524 M, **-13.17 %**, chat-fling-live 8.108 to 8.107, pictures 240 of 240 in both. Don't count these two again. Left for `check-ready-search`: sticker-grid-fling, media-grid-zoom, media-grid-fling (six plays each side) and the four test classes.
- The pictures of chat-fling-live can differ in the dust of hidden text without any fault: its clock starts when the window gets the focus, and the moment of that varies. verify-search has the cure (focus.sh, cross.py). Fix that clock in pair.sh before you compare this scene.

STATE 20:20 UTC, comes before everything below: point 2 is half done by KEY search itself. `check-search-1` = f5e11a70 stands on b4c0e82a now (100 commits newer than before, with 894f50af and be5ba68b in it), two commits: 4bdce13a the code (the pose check is in isAtRest, which both short ways ask) and f5e11a70 the tests. It merges with b692297d without a conflict. Suite 313 classes, 3874 tests, no failure from the branch; guards taken out one by one, each is noticed (verify-search 002aca0d, section F).
So for `check-ready-search`: cherry-pick these two onto b692297d, compile, run RowReplayTests, TransitionTests, MatchedGeometryTests and RestingPaintTests. Not the complete suite again, not the guards again.
What is still missing is the gain on the new main: 894f50af and be5ba68b may have taken a part of the 12 %. KEY search has two packages of b4c0e82a in work (count-later.log): look into verify-search before you count. If the numbers of search-typing and chat-fling-live are there, take them and count only sticker-grid-fling, media-grid-zoom and media-grid-fling (six plays on each side) on b692297d; if not, count all five. The rule of 3 % stays.

Speed work waits in TelegramMessenger/Loom until after the launch (#3576), so nothing is opened now. On the day it opens again three branches have to be ready without another day of work: each on the newest main, few commits, true to the last number. You make them so. Newest main when this was written: b692297d. Take it as the base for everything here and stay on it, also when main moves on.

Read results.md of `verify-boxes`, `verify-search` and `verify-cheap` first. They hold the measurements, the tools and the texts. Don't repeat what they prove, only what the new base can change.

## 1. Boxes: `check-ready-boxes`
From `check-boxes-2` = a88fc05d (on bed25979; it merges with b692297d without a conflict). A box right under an opaque photo is not drawn. Wanted history, in this order:
- c19339f8 whether a picture is opaque is asked of whole blocks of its pixels
- a03b77df a box right under an opaque photo is not drawn, with 48c5fc8f (a photo that finds no place in the atlas hides nothing) and the tests b18294d0 and bab29742 folded in
- a88fc05d the walk over all photos after a frame does less for those that rest
f0481c48 stays OUT: it brings nothing. 48c5fc8f and the tests were written on top of it and need a small change without it: make it, and say what it was.
Then: `cargo test --lib --features capture`, the mutations of verify-boxes that touch what you changed, the LoomDesktop suite (a failure also on b692297d), pictures of media-grid-zoom, media-grid-fling and chat-fling-live, counts of the two media scenes, all threads of media-grid-zoom. New here: once the whole program at a scale of 1.25, pictures of media-grid-zoom against main.

## 2. Search: `check-ready-search`
From `check-search-1` = e31b8079 (four commits on 7b555569). It conflicts with b692297d in Painter.swift, because 894f50af (a view that stands still is drawn without the checks of a moving one) and be5ba68b (a blended view no longer switches the short ways off) changed the same place. First count main b692297d against main 7b555569 in search-typing: part of our gain may be in main already. Then bring over only what still wins. If less than 3 % of search-typing is left, say so and stop: then the branch is not worth a request.
894f50af says that a new early exit at the top of drawMoving needs its condition in drawAfresh too: keep to that.
Then: the LoomDesktop suite, pictures and counts of search-typing, chat-fling-live, sticker-grid-fling, media-grid-zoom and media-grid-fling. At most 0.1 % above main in any of them; media-grid-fling was 0.35 % above in instructions, inside the scatter of 0.65 %: play it six times on each side and settle it.

## 3. The repair: `check-ready-again`
`check-again-0` = 226f33dd (one commit on 2700c9db, merges without a conflict): what our landed #3581 made dearer in ordinary animated frames. KEY base compiles and counts it on 2700c9db: take its numbers from verify-base, only cherry-pick it, compile it and run AnimationTests on b692297d.

## 4. All together: `check-ready-all`
The three on one branch on b692297d. Pictures of all six scenes against main, counts of all six, all threads of the two media scenes, peak memory of the two media scenes (as tools/arena measures it). This is what KEY clock takes against GTK next.

## 5. A text for each request
`text-boxes.md`, `text-search.md`, `text-again.md` in verify-ready, in plain short English: what it does and why, how it works in a few lines (the rule of #3576: the shared part, the step for each system, what it extends or replaces), a table before and after with commit and method, tests that ran, what was not run (macOS, Windows, a real graphics card, times). No claim that no measurement backs. Nothing about prizes.

Order: 1, 3, 2, 4, 5. Push after every finished step. A Release package takes about 30 minutes: build b692297d first, you need it for everything.
Not yours: the zoom (KEY base), the fling (KEY fling), the second thread, times on the clock (KEY clock). Never open a pull request.
