Read VERIFY.md on this branch and follow it: check a finished branch of this fork, don't change it. Push results to verify-KEY early and often.

KEY: prelude
COMMIT: 98a70fc919e14790a91528272aa1535b85c4c991 (branch desktop-prelude-once)
BASE: 533d2fda
WHAT: LoomDesktop prepares the prelude once for all screens.
FIRST: Devkit/desktop, classes whose name contains Prelude, Card, Reopen, Screen or Compile.
SUITES: Devkit/desktop complete, then root complete.
COST: Release packages of BASE and COMMIT, a generated prelude of about 1.2 MB with a core and 40 //@family parts, demo/cards.loom --prelude FILE --tap modal --key escape, five openings: instructions of the main thread for the first and the later modals (callgrind, three runs each). The pictures of the modal have to be equal.
EXTRA: the same merged into the newest main (local merge), compile and run FIRST again.
