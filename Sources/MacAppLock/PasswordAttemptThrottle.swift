import Foundation

struct PasswordAttemptThrottle: Equatable, Sendable {
    private(set) var failureCount = 0

    mutating func registerFailure() -> Int {
        failureCount += 1
        let exponent = min(failureCount - 1, 3)
        return min(8, 1 << exponent)
    }

    mutating func reset() {
        failureCount = 0
    }
}
