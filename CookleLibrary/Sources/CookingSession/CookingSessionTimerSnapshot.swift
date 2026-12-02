import Foundation

private let kCookingSessionTimerSecondsPerMinute = 60

public struct CookingSessionTimerSnapshot: Codable, Equatable, Sendable {
    public let durationSeconds: Int
    public let startedAt: Date

    public var endsAt: Date {
        startedAt.addingTimeInterval(
            TimeInterval(durationSeconds)
        )
    }

    public var durationMinutes: Int {
        durationSeconds / kCookingSessionTimerSecondsPerMinute
    }

    public init(
        durationSeconds: Int,
        startedAt: Date
    ) {
        self.durationSeconds = max(durationSeconds, .zero)
        self.startedAt = startedAt
    }

    static func seconds(forMinutes minutes: Int) -> Int? {
        let (seconds, overflow) = minutes.multipliedReportingOverflow(by: kCookingSessionTimerSecondsPerMinute)
        return overflow ? nil : seconds
    }

    public func remainingSeconds(
        at date: Date
    ) -> Int {
        let seconds = ceil(endsAt.timeIntervalSince(date))
        guard seconds > .zero else {
            return .zero
        }
        return Int(exactly: seconds) ?? Int.max
    }

    public func isExpired(
        at date: Date
    ) -> Bool {
        date >= endsAt
    }
}
