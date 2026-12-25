# KEY search: which switch makes search-typing cheap?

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
