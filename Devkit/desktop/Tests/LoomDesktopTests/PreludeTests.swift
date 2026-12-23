import Foundation
import LoomCompiler
import LoomCore
import XCTest
@testable import LoomDesktop

final class PreludeTests: XCTestCase {
    private func text(_ core: String, family: String? = nil) throws -> String {
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString, isDirectory: true)
        try FileManager.default.createDirectory(at: folder.appendingPathComponent("families"), withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: folder) }
        if let family { try Data(family.utf8).write(to: folder.appendingPathComponent("families/bars.loom")) }
        let prelude = folder.appendingPathComponent("prelude.loom")
        try Data(core.utf8).write(to: prelude)
        return try Prelude(prelude).source.text
    }

    func testBarFadeIsWrittenOut() throws {
        let colors = try text("{{barFadeColors}}"), stops = try text("{{barFadeStops}}")
        XCTAssertTrue(colors.hasPrefix("[color(.background, opacity: 0.6), color(.background, opacity: 0.6), color(.background, opacity: 0.599"), colors)
        XCTAssertTrue(colors.hasSuffix(", color(.background, opacity: 0.0)]"), colors)
        XCTAssertEqual(colors.components(separatedBy: "color(.background, opacity: ").count, 35)
        XCTAssertTrue(stops.hasPrefix("[0.0, 0.4, 0.41875, 0.4375, "), stops)
        XCTAssertTrue(stops.hasSuffix(", 0.98125, 1.0]"), stops)
        XCTAssertEqual(stops.components(separatedBy: ", ").count, 34)
    }

    func testPlaceholdersAreFilledInWhereverTheyStand() throws {
        let colors = try text("{{barFadeColors}}"), stops = try text("{{barFadeStops}}")
        let bar = "component Bar() { VStack {}.gradient(colors: {{barFadeColors}}, angle: 90, stops: {{barFadeStops}}) }"
        let sources = [
            "", "{", "{{", "}}", "component Plain() { VStack { Text(\"{ {\") } }", bar, bar + "\r\n" + bar + "\n",
            "{{barFadeStops}}{{barFadeColors}}{{barFadeStops}}", "a {{barFadeColors}}", "{{barFadeStops}} b", "{{{barFadeColors}}}", "{{{{barFadeStops}}}}",
            "{{barFade}} {{barFadeColors} {{ barFadeStops }} {{BarFadeStops}} {{barFadeStops", "{{other}} {{barFadeColors}} {{other}}",
            "Привіт 👩‍👩‍👧 {{barFadeColors}} é e\u{301}{{barFadeStops}} 漢字 {{", String(repeating: "x{{barFadeStops}}\n", count: 300),
        ]
        for source in sources {
            let expected = source.replacingOccurrences(of: "{{barFadeColors}}", with: colors).replacingOccurrences(of: "{{barFadeStops}}", with: stops)
            XCTAssertEqual(Array(try text(source).utf8), Array(expected.utf8), source)
        }
    }

    func testPlaceholdersOfFamiliesAreFilledIn() throws {
        let stops = try text("{{barFadeStops}}")
        XCTAssertEqual(try text("component Core() { Text(\"{{barFadeStops}}\") }", family: "component Bars() { Text(\"{{barFadeStops}}\") }"),
                       "component Core() { Text(\"\(stops)\") }\n\n//@family bars\ncomponent Bars() { Text(\"\(stops)\") }")
    }

    func testScreensShareOnePreparedPreludeUntilItChanges() throws {
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString, isDirectory: true)
        defer { try? FileManager.default.removeItem(at: folder) }
        try FileManager.default.createDirectory(at: folder.appendingPathComponent("families"), withIntermediateDirectories: true)
        func write(_ name: String, _ text: String) throws -> URL {
            let file = folder.appendingPathComponent(name)
            try Data(text.utf8).write(to: file)
            return file
        }
        let core = try write("prelude.loom", "let gap = 4\nfunc double(x) = x * 2\ncomponent Title(text) { Text(text).padding(gap) }")
        _ = try write("families/bars.loom", "component Bar() { Title(text: \"bar\") }")
        _ = try write("families/cards.loom", "let inset = 9\ncomponent Card() { HStack { Bar(); Title(text: \"card\").padding(inset) } }")
        _ = try write("families/glows.loom", #"""
        shader glow """
        LOOM_FILL(glow) { return half4(half3(loom_arg(u, 0, 0.5)), 1); }
        """
        component Glow() { MetalView("glow", args: [0.25]).frame(width: 40, height: 40) }
        """#)
        let pages = ["bar": "Bar()", "card": "VStack { Card(); Bar() }", "core": "Title(text: str(double(gap)))", "glow": "Glow()", "plain": "Text(\"plain\")"]
        let files = try Dictionary(uniqueKeysWithValues: pages.map { ($0, try write($0 + ".loom", $1)) })
        let prelude = try Prelude.cached(core)
        for name in ["bar", "card", "core", "glow", "plain", "bar", "core", "glow"] {
            let page = try XCTUnwrap(files[name]), source = try XCTUnwrap(pages[name])
            XCTAssertEqual(try Screen.compile(page, prelude: prelude).encoded(), try LoomCompiler.compile(source, prelude: prelude.source.text).encoded(), name)
        }
        XCTAssertTrue(try Prelude.cached(core, refresh: true).source === prelude.source)
        let cache = Screen.Cache(), bar = try XCTUnwrap(files["bar"])
        let old = try Screen.compile(bar, prelude: prelude, cache: cache).encoded()

        _ = try write("families/bars.loom", "component Bar() { Title(text: ) }")
        let broken = try Prelude.cached(core, refresh: true)
        for _ in 0..<2 {
            XCTAssertThrowsError(try Screen.compile(bar, prelude: broken, cache: cache)) { XCTAssertEqual(($0 as? CompileError)?.line, 1) }
        }
        _ = try write("families/bars.loom", "component Bar() { Title(text: \"new\") }")
        let fixed = try Prelude.cached(core, refresh: true), new = try Screen.compile(bar, prelude: fixed, cache: cache).encoded()
        XCTAssertEqual(new, try LoomCompiler.compile("Bar()", prelude: fixed.source.text).encoded())
        XCTAssertNotEqual(new, old)
    }

    func testScreenWithoutAPreludeCompilesLikeItsSourceAlone() throws {
        let page = FileManager.default.temporaryDirectory.appendingPathComponent("page.loom"), prelude = try Prelude(nil)
        let source = "state count = 1\ncomponent Row(title) { Text(title).padding(4) }\nVStack { Row(title: \"a\"); Text(\"\\(count)\") }"
        XCTAssertEqual(try Screen.compile(page, prelude: prelude, source: source).encoded(), try LoomCompiler.compile(source).encoded())
        func problem(_ compile: () throws -> Document) -> String? {
            do { _ = try compile() } catch { return (error as? CompileError)?.description }
            return nil
        }
        for broken in ["VStack {\n    Row(title: \"a\")\n}", "VStack {\n    Text(\"a\"\n}", "Text(missing)"] {
            let alone = problem { try LoomCompiler.compile(broken) }
            XCTAssertNotNil(alone, broken)
            XCTAssertEqual(problem { try Screen.compile(page, prelude: prelude, source: broken) }, alone, broken)
        }
    }
}
