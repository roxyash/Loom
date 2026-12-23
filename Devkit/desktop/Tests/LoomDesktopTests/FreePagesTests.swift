@testable import LoomDesktop
import Foundation
import LoomCompiler
import XCTest

final class FreePagesTests: XCTestCase {
    func testPagesGoBackOnceAfterTheLastOfManyClosedScreens() {
        let clock = Clock(), pages = FreePages()
        var time = 0.0, released = 0
        clock.uptime = { time }
        pages.release = { released += 1 }
        func pass(_ seconds: Double) {
            time += seconds
            clock.advance(to: time)
        }
        pass(0)
        for _ in 0..<50 {
            pages.keep()
            pass(3)
            pages.releaseLater(on: clock)
            pass(FreePages.delay / 2)
        }
        XCTAssertEqual(released, 0)
        pass(FreePages.delay)
        XCTAssertEqual(released, 1)
        XCTAssertNil(clock.next)
        pass(60)
        XCTAssertEqual(released, 1)
        pages.releaseLater(on: clock)
        pages.keep()
        pass(60)
        XCTAssertEqual(released, 1)
    }

    func testAWholeScreenThatClosesOverTheFirstOneFreesPagesAndACardDoesNot() throws {
        func screen(_ source: String) throws -> Screen {
            try Screen(document: LoomCompiler.compile(source), title: "", size: CGSize(width: 400, height: 400), state: [:])
        }
        var released = 0, time = 0.0
        let release = Desktop.freePages.release
        Desktop.freePages.release = { released += 1 }
        defer {
            Desktop.freePages.keep()
            Desktop.freePages.release = release
            (Desktop.layers, Desktop.screen, Desktop.back) = ([], nil, nil)
        }
        let home = try screen("Text(\"Home\")")
        home.clock.uptime = { time }
        Desktop.screen = try Desktop.start(with: home)
        func pass(_ seconds: Double) {
            time += seconds
            frame(400, 400, 1, time)
        }
        pass(0)
        for round in 1...5 {
            try Desktop.show(screen("Text(\"Chat\")"), from: home)
            pass(5)
            XCTAssertEqual(released, round - 1)
            XCTAssertTrue(Desktop.close())
            pass(FreePages.delay / 2)
            XCTAssertEqual(released, round - 1)
            pass(FreePages.delay)
            XCTAssertEqual(released, round)
            try Desktop.show(screen("meta presentation = \"modal\"\nText(\"Card\")"), from: home)
            pass(1)
            XCTAssertTrue(Desktop.close())
            pass(5)
            XCTAssertEqual(released, round)
        }
    }

    #if canImport(Glibc)
    private func residentMegabytes() throws -> Int {
        let fields = try String(contentsOfFile: "/proc/self/statm", encoding: .utf8).split(separator: " ")
        return try XCTUnwrap(Int(fields[1])) / 256
    }

    func testFreedMemoryBelowALiveBlockGoesBackToTheSystem() throws {
        for round in 0..<5 {
            var blocks = (0..<4096).map { [UInt8](repeating: UInt8(truncatingIfNeeded: $0), count: 16_000) }
            let last = blocks.removeLast()
            blocks = []
            let held = try residentMegabytes()
            FreePages().release()
            XCTAssertGreaterThan(held - (try residentMegabytes()), 40, "round \(round)")
            XCTAssertEqual(last.count, 16_000)
        }
    }

    func testPicturesOfWorkerThreadsLeaveNothingBehindWhenAScreenCloses() throws {
        final class Shelf: @unchecked Sendable {
            private let lock = NSLock()
            private var pictures: [[UInt8]] = []
            func add(_ picture: [UInt8]) { lock.withLock { pictures.append(picture) } }
            func clear() { lock.withLock { pictures = [] } }
        }
        let shelf = Shelf()
        defer { FreePages.limitFree(open: true) }
        func decode() {
            DispatchQueue.concurrentPerform(iterations: 24) { number in
                shelf.add([UInt8](repeating: UInt8(number), count: 1 << 20))
                Thread.sleep(forTimeInterval: 0.002)
            }
        }
        FreePages().release()
        let before = try residentMegabytes()
        for round in 0..<10 {
            FreePages.limitFree(open: true)
            decode()
            XCTAssertGreaterThan(try residentMegabytes() - before, 16)
            FreePages.limitFree(open: false)
            shelf.clear()
            FreePages().release()
            XCTAssertLessThan(try residentMegabytes() - before, 8, "round \(round)")
        }
    }
    #endif
}
