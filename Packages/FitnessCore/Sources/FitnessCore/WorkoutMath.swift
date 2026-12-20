import Foundation

public enum WorkoutMath {
    /// Weight x reps over logged working sets (warm-ups excluded).
    public static func volume(_ sets: [SetPerformance]) -> Double {
        sets.filter { $0.isLogged && $0.type != .warmup }
            .reduce(0) { $0 + ($1.weight ?? 0) * Double($1.reps ?? 0) }
    }

    public static func loggedSetCount(_ sets: [SetPerformance]) -> Int {
        sets.filter(\.isLogged).count
    }
}

/// Rest countdown between sets. Stores only the end time, so it survives backgrounding.
public struct RestTimer: Equatable, Sendable {
    public private(set) var endsAt: Date
    public init(startingAt now: Date, seconds: Int) {
        endsAt = now.addingTimeInterval(TimeInterval(max(0, seconds)))
    }
    public func remaining(at now: Date) -> TimeInterval { max(0, endsAt.timeIntervalSince(now)) }
    public func isFinished(at now: Date) -> Bool { remaining(at: now) <= 0 }
    /// Adds or removes time; never goes below zero remaining.
    public mutating func adjust(by seconds: Int, at now: Date) {
        let target = endsAt.addingTimeInterval(TimeInterval(seconds))
        endsAt = max(now, target)
    }
    public static func format(_ interval: TimeInterval) -> String {
        let t = Int(interval.rounded(.up))
        return String(format: "%d:%02d", t / 60, t % 60)
    }
}
