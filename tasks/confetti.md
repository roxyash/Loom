Read VERIFY.md on this branch and follow it: check a finished branch of this fork, don't change it. Push results to verify-KEY early and often.

KEY: confetti
COMMIT: 93877cb4423389937a76b26928deb9f443b08653 (branch feature-letters2d-confetti)
BASE: cc704e20
WHAT: confetti() and the letters of Text in a Physics container are drawn in LoomDesktop.
FIRST: root, Loom2DPortableTests complete; Devkit/desktop, classes whose name contains Physics, Confetti, Letter, Scene, Game or Text.
SUITES: root and Devkit/desktop complete.
COST: Release of BASE and COMMIT, --bench everything-window, chat-fling-live, media-grid-fling: main-thread instructions per scripted frame, three runs each, in turns; must stay the same.
EXTRA: merged into the newest main (local merge), compile, FIRST again; if #2802 is in it, check that a Text with keyframes inside Physics is drawn once.
