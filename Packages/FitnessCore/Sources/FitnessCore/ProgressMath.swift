import Foundation

public struct DatedValue: Equatable, Sendable {
    public var date: Date
    public var value: Double
    public init(date: Date, value: Double) { self.date = date; self.value = value }
}

public struct WeekBucket: Equatable, Sendable {
    public var weekStart: Date
    public var volume: Double
    public var workouts: Int
    public init(weekStart: Date, volume: Double, workouts: Int) {
        self.weekStart = weekStart; self.volume = volume; self.workouts = workouts
    }
}

public struct MeasurementChange: Equatable, Sendable {
    public var latest: Double
    /// Latest minus the entry before it; nil when there is only one entry.
    public var delta: Double?
}

public enum ProgressMath {
    /// Training volume and workout count for each of the last `weeks` calendar weeks, oldest first.
    /// The final bucket is the week containing `now`; empty weeks are included with zeros.
    public static func weeklyBuckets(_ sessions: [DatedValue], weeks: Int, now: Date, calendar: Calendar) -> [WeekBucket] {
        guard weeks > 0, let current = calendar.dateInterval(of: .weekOfYear, for: now)?.start else { return [] }
        let starts: [Date] = (0..<weeks).reversed().compactMap {
            calendar.date(byAdding: .weekOfYear, value: -$0, to: current)
        }
        var buckets = starts.map { WeekBucket(weekStart: $0, volume: 0, workouts: 0) }
        for s in sessions {
            guard let wk = calendar.dateInterval(of: .weekOfYear, for: s.date)?.start,
                  let i = buckets.firstIndex(where: { $0.weekStart == wk }) else { continue }
            buckets[i].volume += s.value
            buckets[i].workouts += 1
        }
        return buckets
    }

    /// The start of every day that has at least one workout.
    public static func trainedDays(_ dates: [Date], calendar: Calendar) -> Set<Date> {
        Set(dates.map { calendar.startOfDay(for: $0) })
    }

    /// Consecutive trained days ending today. A streak that ended yesterday still counts,
    /// so it doesn't read as broken before you've had the chance to train today.
    public static func currentStreak(trained: Set<Date>, now: Date, calendar: Calendar) -> Int {
        var day = calendar.startOfDay(for: now)
        if !trained.contains(day), let y = calendar.date(byAdding: .day, value: -1, to: day) { day = y }
        var count = 0
        while trained.contains(day) {
            count += 1
            guard let prev = calendar.date(byAdding: .day, value: -1, to: day) else { break }
            day = prev
        }
        return count
    }

    /// Best estimated one-rep max in each session, oldest first. Sessions without a usable set are skipped.
    public static func oneRepMaxSeries(_ sessions: [SessionPerformance]) -> [DatedValue] {
        sessions.compactMap { s in
            let best = s.sets
                .filter { $0.isLogged && ($0.type == .normal || $0.type == .superset) }
                .map { RecordsCalculator.estimatedOneRepMax(weight: $0.weight ?? 0, reps: $0.reps ?? 0) }
                .max()
            return best.map { DatedValue(date: s.date, value: $0) }
        }
        .sorted { $0.date < $1.date }
    }

    public static func measurementChange(_ points: [DatedValue]) -> MeasurementChange? {
        let sorted = points.sorted { $0.date < $1.date }
        guard let last = sorted.last else { return nil }
        let delta = sorted.count >= 2 ? last.value - sorted[sorted.count - 2].value : nil
        return MeasurementChange(latest: last.value, delta: delta)
    }

    /// Calories per day for the `days` days up to and including `now`, oldest first.
    public static func dailyTotals(_ entries: [DatedValue], days: Int, now: Date, calendar: Calendar) -> [DatedValue] {
        guard days > 0 else { return [] }
        let today = calendar.startOfDay(for: now)
        var totals: [Date: Double] = [:]
        for e in entries { totals[calendar.startOfDay(for: e.date), default: 0] += e.value }
        return (0..<days).reversed().compactMap { back in
            calendar.date(byAdding: .day, value: -back, to: today).map { DatedValue(date: $0, value: totals[$0] ?? 0) }
        }
    }
}
