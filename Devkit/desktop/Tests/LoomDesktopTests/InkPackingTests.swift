@testable import LoomDesktop
import XCTest

final class InkPackingTests: XCTestCase {
    func testChannelsRoundToTheNearestByte() {
        for byte in 0..<255 {
            let half = (Double(byte) + 0.5) / 255
            for value in [half.nextDown.nextDown, half.nextDown, half, half.nextUp, Double(byte) / 255] {
                let expected = UInt32((value * 255).rounded())
                XCTAssertEqual(Ink(value, value, value, value).packed, expected * 0x0101_0101, "\(value)")
            }
        }
        XCTAssertEqual(Ink(-1, 2, .infinity, -.infinity).packed, 0x00ff_ff00)
    }
}
