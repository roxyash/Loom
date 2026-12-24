# How a finished branch is verified

You check a finished commit of this fork against main. You don't change it. The faster the first totals are there, the better: the pull request waits for them.

The task names KEY, COMMIT, BASE, FIRST (the tests that matter most), SUITES, and sometimes PICTURES or COST.

## Setup

- `git fetch origin` and `git fetch https://github.com/TelegramMessenger/Loom main`, then `git checkout --detach COMMIT`.
- Swift: the official Docker image that the Linux workflow of the commit uses (start dockerd, export /usr to /opt/swift). Commands and packages: `.github/workflows` of the commit. Follow them, including the environment variables.
- Use all cores. Build the parts in parallel where they don't wait for each other: the Rust host library (`Devkit/gpui`, release, features of the workflow), the root package, `Devkit/desktop`. One build folder for each, kept for the whole session.

## Order

1. Compile. If it fails, report the errors at once, with the smallest fix as a patch in the report. Don't push it to the branch.
2. The tests in FIRST. Report the totals at once.
3. The suites in SUITES, complete. Report each one as soon as it is done.
4. A failing test: run it alone twice, then on BASE. Say whether main fails too, and give the message of the failure.
5. PICTURES: headless LoomDesktop (`--shot`) from Release builds of BASE and COMMIT, same document, same size, same time. Look at every picture yourself and say what is visible.
6. COST: instructions of the main thread with `perf stat` if the machine allows it, otherwise callgrind, BASE and COMMIT in turns. No times from a shared machine.

## Report

After every finished step a message under 900 characters that starts with KEY: what ran, on which commit, totals (run, skipped, failed), what comes next. Keep the same facts in `results.md` on origin branch `verify-KEY`, pictures in `pictures/` there. Push it after EVERY finished step, starting with the compile result, not at the end: the session can be cut off at any time, and only what is pushed counts. Before you start, look whether `verify-KEY` exists already, and go on where it stops instead of repeating it. Never invent a result, and say what did not run.

## Limits

- Push only to `verify-KEY`. No other branch, no pull requests, issues or comments.
- GitHub Actions is blocked for this fork: start no runs, push to no `check-*` branch, use no other repository for runs.
- At most 5 GitHub API requests, use plain git.
- Author and committer roxyash <47809943+roxyash@users.noreply.github.com>, short factual subjects, no trailers, no long dash anywhere.
