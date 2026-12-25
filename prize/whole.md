# KEY whole: everything for the zoom in one branch on the newest main, the candidate for the pull request

Branch `check-whole-0` (its newest commit): main bed25979, the four commits of `check-cheap-0`, the port of `check-kept` (b404f144 = check-notes-0 plus one commit: a kept look needs no second question), one line that joins them, and the fix of SceneCarryTests from check-carry-2. Read prize/carry.md, prize/notes.md and prize/cheap.md first. Fixes go to `check-whole-1` and following.
Before the first build look at `verify-carry`, `verify-notes`, `verify-cheap` and the branches `check-carry-2`, `check-notes-1`, `check-cheap-1` and later ones: take every fix that is there, name the commit you took it from. Look again before every new step. Those sessions check the parts one by one, you check the sum: don't repeat their splits.

1. Compile (debug with tests, Release). Then SceneCarryTests, the carry tests in Devkit/gpui, the complete LoomDesktop suite, the root suite, `cargo test --lib --features capture`. A failure: alone twice, then on main bed25979.
2. Packages: main bed25979 and whole. Pictures `pair.sh media-grid-zoom 26,64,140 main main+ whole`, all 240 steps, with the number of m.
3. Counts, main twice, whole: media-grid-zoom. Mean of all 240, the 10 change frames, the step after each of them, p99 (third largest), max. Goal: mean far under main; change frames, p99 and max not above main.
4. Pictures and counts of media-grid-fling, chat-fling-live, sticker-grid-fling, search-typing, chat-stream-burst: no scene dearer than the scatter of main, no other picture.
5. Peak memory of media-grid-zoom and chat-fling-live, five runs of each side in turns: VmHWM and private memory at the end. The kept scene must not cost memory in scenes that never use it.
6. How often does a photo that arrives turn a moved step into a full one in media-grid-zoom? The bench announces each photo with loom_host_redraw. Give the number of full steps with that cause and their cost.
7. Write down for the text of a pull request: the table before and after, tests that ran, what was not checked.
