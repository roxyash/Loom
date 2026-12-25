# KEY search: which switch makes search-typing cheap?

STATE 14:12 UTC, what comes next (steps 1 to 6 are done, thank you). Speed requests wait until the app runs on Linux and Windows (Loom #3576), so this branch is made complete now and opened then. Be right instead of fast, never open a pull request.
A. check-search-1 against main 56fd92cd: counts of search-typing (main twice), chat-fling-live, media-grid-zoom, media-grid-fling, sticker-grid-fling; pictures of all 240 steps of search-typing, chat-fling-live and sticker-grid-fling. The 11.8 % come from the draft 279864ed, the clean version has three more guards, so its own number is needed.
B. The time of all threads per step of search-typing, main against check-search-1, 10 plays each in turns (KEY qt found Loom / Qt = 1.11 there, how much of it is gone?).
C. The maintainers wrote at #3581: "Taking out one guard after the other to see whether a test notices is how we would like every such change to be checked." So: the same table for every guard with the tests that are IN the branch, not only with the throwaway build.
D. The fault under `.rotation(4)` that main has: does 650c97ce on today's main repair it? If not, the smallest document that shows it, as a test, on a branch of its own (check-turned-rows-0). A fault that a person sees can go out before the launch.
E. Then your point 3 on check-search-2: clusters and break places are kept when only the colours of a part change. First the bound: how many of the 4.05 M per key step belong to texts whose letters are the same as before. Under 1.5 M: write it down and stop.
F. Rebase check-search-1 on today's main (after ebdf3cb2), build, LoomDesktop suite.

Branch `check-search-now` (279864ed, on main 3df91682). It has switches in the environment variable TRY, off by default:
- calm: a running transition no longer switches off the replay of rows and the skipping of containers in the whole window
- away: a row out of sight is not drawn because of that
- unseen: a transition out of sight asks for no new frame
- still: transitions end at once (NOT a candidate, only the upper bound)

Why: in search-typing the strip of people has `.transition(.pop)`, a key comes every 10 steps and the spring lasts about 130 steps, so a transition runs in nearly every step. On an older main (fe095f75) the mean was 9.41 M per step: 24 key steps 33.4 each, 40 wheel steps 8.8, 32 steps after the wheel 5.2, 144 others 6.5.

1. `prepare.sh origin/check-search-now now`.
2. Counts, search-typing: no switch twice, calm, away, calm,away, unseen, unseen,calm,away, still. Table by kind of step (key, wheel, after the wheel, others).
3. The same for chat-fling-live: no switch, calm,away, unseen,calm,away.
4. Pictures of search-typing and chat-fling-live, all 240 steps: no switch, no switch again, calm,away, unseen,calm,away.
Decision, set beforehand: 10 % or more of the mean of search-typing with right pictures = worth building cleanly. Under 5 % = dropped.
5. If calm,away or unseen wins: find out by reading and with a test for each case WHEN the shortcut is wrong (a transition that moves its neighbours, a transition inside a scroll view, a clipped or blended parent, a sticky header, a row that leaves during the flight). Then write the clean version without switches on newest main as `check-search-1`, with tests in the style of the neighbours, and run steps 2 to 4 and the whole LoomDesktop suite on it.
6. In any case split what a key step costs (33 M): layout, text, painting, GPUI. Use the inclusive costs that callgrind gives on x86_64 with `--dump-line=no` (tools/cg.py). Name the three largest parts that nobody works on. Open pull requests that touch search: #3278 (Typesetter), #3546 and #3494 are merged.

## Where the switches would be wrong (read on main 3df91682, nothing of it was run)
P = Painter, T = Transitions, R = RowReplay, S = Screen (.swift). `box` and `fades` are in TransitionTests.swift:47-50 (window 200x200, view 40x40).
- search-typing.loom:30 and :34 use `.sticky()`, so skipsContainers is always off there (P:269, P:326): only the isCalm half of `calm` can act in the search.
- Equal pictures prove only what the scenes contain. A test that paints every step cannot see a missing wake: tests of `unseen` have to check `wake`. compare() runs `calm` on both sides and cannot see a mistake of it.

unseen, the transition freezes (draw(0), draw(1, on: true), then wake must not be nil):
1. a raised (presented) view, P:851, P:419-462; 2. a view drawn away from its layout frame (offset, scale, rowPin), P:913-915: `.margin(top: 300).offset(y: -250)`; 3. a flight across the window in a scrolled strip, T:193, T:206: `.margin(leading: 260)` with `fade/1/linear+x-400`; 4. a picture larger than its frame (scale over 1, shadow, blur), P:931, P:950: `.margin(leading: 220)` with `grow@3/1/linear` and with `.shadow(radius: 30)`; 5. a removed view stays in memory until the next paint, T:110-111: exit at `.margin(leading: 300)`, wake not nil, after draw(2.1) `transitions.isEmpty`.
away, a visible part is missing: 6. a row or child that enters with a shift over 60 px, R:118-125, R:203-221: 8 rows of 40 px, `slideTop@100/1/linear` in the last one, draw(1) must show it at y 180; 7. the same for a leaving view, R:124: draw(1.95) must show it at y 185. `pop` is safe.
calm, right as written but wrong if a guard gets lost: 8. a leaving view that was the last child, P:705, P:727, P:744 (TransitionTests:53); 9. the moving view itself, P:870 against P:880-897 (TransitionTests:53, :69); 10. matched geometry, P:879, P:945 (MatchedGeometryTests:203, :216, :239).
Read and found safe: moving neighbours (P:1404), clipped or blended parent (P:1225, P:727), sticky header (P:530, P:738), a view removed while it enters (T:213), hit testing and hover (S:855-938, S:1084-1126; TransitionTests:375). Not settled: RowMoves.swift:74 and :87 ask for no frame of their own.
Proposal for the clean version, covers 1 to 7: a transition counts as seen once drawAfresh reaches a moving view or a view is presented; isAway may overlook only transitions without a shift that stay within 60 px; one last frame is asked for at the end.
