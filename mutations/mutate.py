import sys
prelude, screen = "Devkit/desktop/Sources/LoomDesktop/Prelude.swift", "Devkit/desktop/Sources/LoomDesktop/Screen.swift"
edits = {
    "cache-ignores-the-prelude": (screen, " hit.prelude === prelude.source,", ""),
    "prelude-never-renewed": (prelude, "if let previous, keys == previous.inputs, declarations == previous.declarations, contracts == previous.contracts {", "if let previous {"),
    "prelude-always-renewed": (prelude, "            self = previous\n            return\n", "            _ = previous\n"),
    "no-prelude-is-not-empty": (prelude, 'static let none = Source("")', 'static let none = Source("component Row(title) { Spacer() }")'),
}
if len(sys.argv) == 1:
    print(" ".join(edits))
else:
    path, old, new = edits[sys.argv[1]]
    text = open(path).read()
    assert text.count(old) == 1, (path, text.count(old), old)
    open(path, "w").write(text.replace(old, new))
