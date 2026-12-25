**A push can bring READ-FIRST.md from outside (git pull --rebase): read it when it changes, twice it was missed.** **25 December, 17:50 UTC: the owner has decided to go on, but only with what closes the three conditions that are left (fling main thread, zoom time of all threads, mean and p99). READ-FIRST.md on your verify branch says what your piece is. It comes before every STATE in this folder. The sessions change, keep, tap, search2, cold, thread, system, carry, whole have ended.**

# Work on issue #1384: LoomDesktop on Linux against native apps

Goal of the issue: in media-grid-zoom, media-grid-fling and search-typing frame time, p99, main-thread CPU and peak memory at or below a native app, with no regression in other scenes. "Frame time" in tools/arena is process CPU per frame of ALL threads. A change that makes a step cheaper has to keep every picture byte for byte.

## Machine
- Ubuntu 24.04 x86_64, all cores yours. Swift: the image the Linux workflow of the commit uses (`.github/workflows`; start dockerd, copy or export its /usr to /opt/swift and put /opt/swift/usr/bin or /opt/swift/bin first in PATH). Rust: rust-toolchain.toml picks the version. If one download is blocked, try the other source (download.swift.org), and if both are blocked say which one and stop.
- Packages: `apt-get install -y ffmpeg libasound2-dev libfontconfig-dev libwayland-dev libx11-dev libx11-xcb-dev libxcb-randr0-dev libxcb-xfixes0-dev libxkbcommon-dev libxkbcommon-x11-dev mesa-vulkan-drivers pkg-config xvfb valgrind lld binutils`, plus what the workflow lists.
- `git fetch origin work-notes` and take `tools/` and `prize/` of it to a folder outside the clone: `mkdir -p ~/kit && git archive origin/work-notes tools prize | tar -x -C ~/kit`.
- The branches of the task are in origin (roxyash/Loom). Main: `git fetch https://github.com/TelegramMessenger/Loom main`.

## Tools (bash, results in $R, default ~/r)
- `tools/prepare.sh COMMIT NAME` builds the Release package of COMMIT with a mark for every bench tick and a picture tool, both throwaway, in $R/pkg/NAME. Two builds side by side are fine if memory allows it.
- `tools/count.sh PKG:SCENE[:NAME=VALUE...] ...` callgrind, user instructions of the main thread for each of the 240 steps; prints mean, median, p95, p99, max. Compare means over ALL 240 steps. A step that main skips must not make the other side look dear. All single steps are in $R/cg/TAG/frames.json (step f is part f + 31).
- `tools/pair.sh SCENE TICKS RUN...` pictures of all 240 steps against the first RUN, byte for byte. Always play the first package a second time (`main main+ other`): that is the noise. LOOM_ATLAS_ALONE is not known to main, so a photo at another place of the shared atlas may differ by one level at its edge; say how many steps and how large, don't call that equal.
- These scripts ran on arm64 so far, in another container. If one fails, fix your copy and push the fix with your results.
- No times from this machine, except where the task asks for them.

## Report
- Results: branch `verify-KEY` in origin, an ORPHAN branch with only `results.md`, your scripts, raw `frames.json` and small logs. Push after EVERY finished step, first after the first successful build: the session can be cut off at any time. If the branch exists already, go on where it stops.
- results.md: newest first, numbers with the exact command and commit, what is measured and what is only read, what did not run. Never invent a number, never call something equal that you did not compare.
- Code you write goes to branches `check-KEY-N` in origin (throwaway quality is fine, one idea per commit), never to main or to somebody else's branch.

## Limits
- No pull requests, issues, comments, releases or workflow runs. No pushes to TelegramMessenger. No branch with another prefix than `verify-` and `check-`.
- At most 5 GitHub API requests, use plain git.
- A Release package takes long here (Swift 1596 s, the library 388 s, measured by KEY change), so build two packages side by side if memory allows, and push a line "building, since HH:MM" to results.md before a wait of more than ten minutes: a session without a sign for an hour was taken for dead once and started a second time. Use the wait for reading. Your turn ends when the task is done, not when a build starts.
- The pinned gpui fork (Cargo.lock) stays unchanged. No new unsafe code, no comments in code, no change to benches, fixtures or arena tools.
- Author and committer roxyash <47809943+roxyash@users.noreply.github.com>, short factual subjects, no trailers, no mention of any AI tool, no long dash in any text.
- Don't ask questions. Decide, write the reason down and go on.
