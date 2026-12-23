import sys

edits = {
    "module-name-only": [("Sources/LoomCompiler/Modules.swift",
        "LoomCompiler.identicalSource(self.input.id, input.id)", "self.input.id.split(separator: \"/\").last == input.id.split(separator: \"/\").last"),
        ("Sources/LoomCompiler/Modules.swift", "           LoomCompiler.identicalSource(entries[index].input.text, input.text) {", "           true {")],
    "line-end-not-counted": [("Sources/LoomCompiler/Syntax.swift", 'byte >= 128 || byte == UInt8(ascii: "\\r") ? 1 : 0', "byte >= 128 ? 1 : 0")],
    "text-without-table": [("Sources/LoomCompiler/Syntax.swift", "guard !codes.isEmpty, codes[range].allSatisfy({ $0 < 128 }) else", "guard !codes.isEmpty else")],
    "comment-ends-only-at-newline": [("Sources/LoomCompiler/Syntax.swift", 'if character == UInt8(ascii: "\\n") || chars[i] == "\\r\\n" {', 'if character == UInt8(ascii: "\\n") {')],
    "separators-stay-in-text": [("Sources/LoomCompiler/Parser.swift", "            copied = end + 1\n", "            copied = end\n")],
    "letters-by-bytes": [("Sources/LoomCompiler/Codegen.swift", "guard byte < 128 else { return .max }", "guard byte < 128 else { continue }")],
    "marks-forget": [("Sources/LoomCompiler/Codegen.swift", "marks |= Scope.mark(name)", "marks = Scope.mark(name)")],
    "let-of-any-scope": [("Sources/LoomCompiler/Codegen.swift", "func declaresLet(_ name: String) -> Bool { declaration(of: name)?.scope.lets.contains(name) ?? false }",
        "func declaresLet(_ name: String) -> Bool { lets.contains(name) || parent?.declaresLet(name) ?? false }")],
    "caller-not-asked": [("Sources/LoomCompiler/Codegen.swift", "declaration(of: name)?.reference ?? outermost.caller?.lookupLocal(name).map(Reference.local)", "declaration(of: name)?.reference")],
    "caller-of-first-scope": [("Sources/LoomCompiler/Codegen.swift", "?? outermost.caller?.lookupLocal", "?? caller?.lookupLocal")],
    "names-not-made-relative": [("Sources/LoomTools/Portable/PortableCheck.swift",
        "        document.symbols?.assignRootFile(file.lastPathComponent, directories: [folder.path, folder.standardizedFileURL.resolvingSymlinksInPath().path])\n", "        _ = folder\n")],
    "equal-letters-equal-source": [("Sources/LoomCompiler/Codegen.swift", "        return difference == 0\n", "        return cached == source\n")],
    "last-byte-decides": [("Sources/LoomCompiler/Codegen.swift", "difference |= old[index] ^ new[index]", "difference = old[index] ^ new[index]")],
    "length-not-compared": [("Sources/LoomCompiler/Codegen.swift", "        guard old.count == new.count else { return false }\n", "        guard old.count <= new.count else { return false }\n")],
}

if len(sys.argv) == 1:
    print(" ".join(edits))
else:
    for path, old, new in edits[sys.argv[1]]:
        text = open(path).read()
        assert text.count(old) == 1, (path, text.count(old), old)
        open(path, "w").write(text.replace(old, new))
