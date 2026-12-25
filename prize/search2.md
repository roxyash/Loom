# KEY search2: the second round of search-typing

The aim: the mean of the main thread in search-typing at or below GTK 4.20. On the clock main stands at 1.40 of GTK (verify-gtk cb1f2903). The first round, `check-search-1` = f5e11a70, takes 13.2 % of the instructions and 13 % of the time of a frame on the main thread (verify-search 1df7013e, sections F and B). By calculation that leaves about 1.22, so **about 18 % more has to go: from 8.52 M per step to about 7.0**. Nothing of this is proven on the clock, KEY clock measures it.

Where the 8.52 M are (check-search-1 on main b4c0e82a, mean of 240 steps):

| kind | steps | M per step | share of the mean |
|---|---|---|---|
| others (only a transition runs) | 144 | 5.88 | 41 % |
| key | 24 | 30.22 | 35 % |
| wheel | 40 | 8.28 | 16 % |
| after the wheel | 32 | 4.46 | 7 % |

The bound of the first round: with transitions that end at once (`still`) the others cost 3.88 M on an older main, and 29 of the 240 steps are not painted at all.

Read results.md of verify-search first, all of it: the tools (prepare.sh, count.sh, kinds.py, keys.py, pair.sh, focus.sh, cross.py, mut.sh, suite.sh), what was tried and dropped (`unseen`, clusters kept over a highlight: 0.61 M per key step), and which guards are needed. Don't repeat any of it. Base of everything here: main 5985f907 with 4bdce13a and f5e11a70 on it, called `base`. (b692297d does not compile on Linux, 5985f907 is the next commit and adds the one missing line.) Fix the clock of the hidden text's dust in pair.sh, as section F says.

## 1. Split the "others" (first, push it at once)
Inclusive costs of the 144 others as keys.py does it for the keys: painter (which rows and views are drawn afresh, which are replayed, survey), GPUI Window::draw, renderer with damage, layout, timers and wakes, the rest. Beside it one number per part: how much of it is done for things that did not change in this step. Then the same table for the wheel steps, shorter.

## 2. Bounds with throwaway switches, before anything is built
For each idea a switch, a count of search-typing, no pictures yet. An idea goes on when it takes **0.26 M or more off the mean (3 %)**.
- a. In a step in which only the strip of people moves, everything outside the strip is taken over from the frame before without looking at it. For the zoom we keep a finished scene and move it (`check-wheel-21`, `Carry` in Devkit/gpui/src/desktop/stage): read whether a scene that stays, with one part drawn anew, fits into the same mechanism. One mechanism for both is what the maintainers want, a second one beside it is not.
- b. Layout in a step without a key: is any done, and for what?
- c. Damage and the renderer: what is walked for shapes that are the same as in the frame before?
- d. Key steps: rows that stay but get new props (updateProps 2.69 M, updateRowLocals 2.52, they overlap), rows surveyed for replay (1.62), a new Look for changed rows (1.29).
- e. What your split shows that is not in this list.

## 3. Build the winners
One commit for each idea on `check-search2-N`, on top of check-search-1, newest main's style, no comments, no unsafe, one implementation for all systems. For each: when is the shortcut wrong, a test for each case, each guard taken out once to see that a test notices. Then pictures of search-typing, chat-fling-live and sticker-grid-fling (240 each), counts of all six scenes (at most 0.1 % dearer anywhere), the LoomDesktop suite.

Before you build one: `gh` is not there, so look with `git ls-remote https://github.com/TelegramMessenger/Loom.git 'refs/pull/*/head'` only if you need a pull request's code, and never take code from it. Others are at work on Typesetter.swift (the handoff of a TextBlock) and on LoomTextCache.swift (shared traversals): stay out of these two files.

Never open a pull request, never write in an issue. Push after every finished step.
