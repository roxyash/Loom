# KEY cheap: four small commits that make a painted frame of an animated change cheaper

Branch `check-cheap-0` = 06d98061, four commits on main ce0d1e34, only Swift in LoomDesktop (Animations, BoxLook, Look, Painter). Never compiled. If all holds this becomes a pull request of its own, so it has to be true to the last detail. Fixes go to `check-cheap-1` and following.
c7b984c0 a painted element looks up its motion once. c2798858 an animated change asks once per parent whether its elements were shown. d369741e an empty style value is found by its case. 06d98061 a motion that starts from the frame before aims only at what can differ, and the look is worked out once.

1. Compile, then the complete LoomDesktop suite and the root suite. A failure: alone twice, then on ce0d1e34.
2. Packages of main ce0d1e34, of each of the four commits (they are incremental) and of the last one.
3. Counts, main twice, then the last commit: media-grid-zoom, chat-fling-live, media-grid-fling, sticker-grid-fling, search-typing, chat-stream-burst. Mean of all 240 steps, the 10 dearest steps of main, p99, max.
4. media-grid-zoom after each single commit: what does each one bring? A commit under 0.5 % of the change frames gets left out, say so.
5. Pictures of the same six scenes, all 240 steps: main, main again, the last commit. The shared atlas may shift photos: compare main with main first.
6. Correctness by reading and by test. c7b984c0: every path that writes `motions` has to clear or set `latest`, also a mutation inside a Motion that changes nothing in the dictionary, and an element that is freed and whose address comes back within one paint. 06d98061: the short way for an element that has just been given a motion leaves out fill, border colour, blur, path, sides: show for each one that it cannot differ there (start from `left`, from `track`, with state colours, hover animation, `lands`, `keeps`, right to left, borderSides, a dash, an svg, a gradient, a mask) and write a test for each case that is not already covered. A test must fail when the guard for its case is removed.
7. Write down, for the text of a pull request: what changed in one sentence per commit, the table before and after, tests that ran, what was not checked (macOS, Windows, wall time).
