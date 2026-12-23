# How a small measured speed-up is prepared

Base: `git fetch https://github.com/TelegramMessenger/Loom main && git checkout --detach FETCH_HEAD`. Read CONTRIBUTING.md and the house rules in README.md.

Models in the git log: #2628, #2630, #2641, #2644, #2661. One idea, one or two files, 7 to 150 lines. Look for work that real frames repeat: hashing, copies, allocations, lookups, exclusivity checks, retain and release, boxes, generic code that isn't specialized, work for clipped or unchanged things.

## Proof

- Release build. Show with Callgrind or perf that a real bench scene (`LoomDesktop --bench NAME`, the scenes of tools/arena) runs the code. For work outside of frames, name the real action that runs it.
- Instructions with Callgrind and time as the median of five ABBA blocks on one core, before and after.
- NEW BAR (21:35 UTC, 23 December): the maintainers closed #2697, whose operation got twice as fast, because it saved 4 microseconds a frame. A piece stands alone only if a whole frame of one real scene gets at least 5 % cheaper (instructions or time), or a real action such as opening a document gets 5 % faster as a whole. Look at the share in the profile first. Smaller finished gains go on one common branch `small-cloud-KEY-bonus`, one commit each with one line of numbers.
- No scene gets slower. Same pixels and results, no API change, no bench or fixture edits.
- State what was measured and what was not. Micro timing is not frame time. Never invent numbers, drop what doesn't hold.

## Rules

- A test covers the behaviour and fails when it breaks.
- `swift test` in every touched package (the root for `Sources/`, and `Devkit/desktop`), `cargo test --release --locked --features capture` in `Devkit/gpui` if touched. `scripts/unsafe-diff.sh` clean.
- No comments in code, no unsafe code, no unbounded caches, no new dependencies.
- Swift: official Docker image of the Linux workflow (start dockerd, export /usr to /opt/swift).
- Author and committer roxyash <47809943+roxyash@users.noreply.github.com>, short factual subject, no body, no trailers, no long dash anywhere.
- No issues, comments, pull requests or Actions. The GitHub API limit is shared: at most 5 API requests in all, use plain git.

## Hand over

Each piece as soon as it is ready, best gain per line first:

1. Branch `small-cloud-KEY-TOPIC` on the newest main, one commit, pushed to origin.
2. Its text as `BRANCH.md` on origin branch `small-notes-KEY`: title, Key change, Reason, Screenshot/video result (nothing visible, how equal output was checked), Testing with a table (machine, base commit, method, before, after, saved) and test totals, Confirmation.
3. Fetch main, check that nobody landed the same, go on with the next.

Aim for four pieces in 3 hours. End with messages under 1500 characters: pieces with numbers, what was dropped and why.
