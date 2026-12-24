Read VERIFY.md on this branch and follow it: check a finished branch of this fork, don't change it. Push results to verify-KEY early and often.

KEY: flights-merged
COMMIT: a local merge that you make yourself and don't push: git checkout --detach the newest main of https://github.com/TelegramMessenger/Loom (say which), then git merge --no-ff 4ae6c25c7859334c719893278927f5d3c372e3fe (branch flights-box).
BASE: that main
WHAT: views with flightSource fly between the documents of a window in LoomDesktop. Main has #2819, which closes the pictures of screens that are gone. Both touch media.rs, Images.swift and Screen.swift.
FIRST: compile Devkit/gpui (release, features capture), the root package with tests, Devkit/desktop with tests. Then Devkit/desktop, all classes whose name contains Flight, Card, Image, Picture, Media, Scene or Row.
SUITES: Devkit/desktop, root, Devkit/gpui, complete, in this order.
EXTRA: can a card that is closed while its picture is still flying lose that picture? File and line. If it can, a failing test in the report.
