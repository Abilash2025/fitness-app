import Foundation

/// Timestamp-based timer. Nothing ticks in the background: elapsed time is always
/// computed from stored dates, so it survives backgrounding and app termination.
public struct WorkoutTimer: Codable, Equatable, Sendable {
    public private(set) var startedAt: Date
    public private(set) var endedAt: Date?
    public private(set) var pausedAt: Date?
    public private(set) var pausedTotal: TimeInterval

    public init(startedAt: Date, endedAt: Date? = nil, pausedAt: Date? = nil, pausedTotal: TimeInterval = 0) {
        self.startedAt = startedAt; self.endedAt = endedAt
        self.pausedAt = pausedAt; self.pausedTotal = pausedTotal
    }

    public var isFinished: Bool { endedAt != nil }
    public var isPaused: Bool { pausedAt != nil && endedAt == nil }

    public func elapsed(at now: Date) -> TimeInterval {
        let end = endedAt ?? pausedAt ?? now
        return max(0, end.timeIntervalSince(startedAt) - pausedTotal)
    }

    public mutating func pause(at now: Date) {
        guard endedAt == nil, pausedAt == nil else { return }
        pausedAt = now
    }

    public mutating func resume(at now: Date) {
        guard endedAt == nil, let p = pausedAt else { return }
        pausedTotal += max(0, now.timeIntervalSince(p))
        pausedAt = nil
    }

    public mutating func finish(at now: Date) {
        guard endedAt == nil else { return }
        endedAt = pausedAt ?? now
        pausedAt = nil
    }

    public static func format(_ interval: TimeInterval) -> String {
        let total = Int(interval.rounded(.down))
        let h = total / 3600, m = (total % 3600) / 60, s = total % 60
        return String(format: "%02d:%02d:%02d", h, m, s)
    }
}
