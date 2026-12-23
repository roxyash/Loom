# How a feature for LoomDesktop is prepared

Base: `git fetch https://github.com/TelegramMessenger/Loom main && git checkout --detach FETCH_HEAD`. Read CONTRIBUTING.md, the house rules in README.md, Devkit/desktop/README.md and the docs page of the feature.

LoomDesktop on Linux and Windows does what LoomUI on macOS does: same syntax, same look, same behaviour. No new element kinds, no new syntax, no new design. Models: #2647 (Scene3D on Linux and Windows).

## Rules

- Shared code moves into a portable target and LoomUI keeps using it, so there is one copy of the logic. macOS behaviour stays the same.
- Nothing is computed or drawn while nothing moves, and a document without the feature pays nothing.
- Tests without a window and with a fixed clock, each fails without its change. `swift test` in the root and in `Devkit/desktop`, `cargo test --release --locked --features capture` in `Devkit/gpui` if touched, all compared with main.
- `scripts/unsafe-diff.sh` clean. No comments in code, no unsafe code, no unbounded caches, no new dependencies, no edits of benches and fixtures.
- Docs pages stay under 30,000 bytes and say what works on which platform.
- Swift: official Docker image of the Linux workflow (start dockerd, export /usr to /opt/swift).
- Author and committer roxyash <47809943+roxyash@users.noreply.github.com>, short factual subjects, no body, no trailers, no long dash anywhere.
- No issues, comments, pull requests or Actions. The GitHub API limit is shared: at most 5 API requests in all, use plain git.

## Hand over

Check first with the git log and the code that the gap is still there, and write down the scope: what works after the change and what is left out. Prefer a smaller complete feature over a large unfinished one, and split when a part is useful alone.

1. Branch `feature-KEY-TOPIC` on the newest main in reviewable commits, pushed early to origin.
2. On origin branch `feature-notes-KEY`: `ISSUE.md` (title, what is missing with a short example, scope, acceptance criteria, how to verify), `PR.md` (title, Key change, Reason, Screenshot/video result, Testing with totals, what was not tested, Confirmation), and PNG pictures before and after from headless LoomDesktop.
3. Never invent results. An honest gap in the list is fine.

End with messages under 1500 characters: what works, test totals, what is left out.
