import Foundation

enum Guards {
    static let all = Set((ProcessInfo.processInfo.environment["LOOM_GUARD"] ?? "").split(separator: ",").compactMap { Int($0) })
    static func off(_ number: Int) -> Bool { all.contains(number) }
}

func on(_ number: Int, _ holds: Bool) -> Bool { holds || Guards.off(number) }
