import Foundation

public struct WeightPoint: Equatable, Sendable {
    public var date: Date
    public var kg: Double
    public init(date: Date, kg: Double) { self.date = date; self.kg = kg }
}

public enum BodyMetrics {
    /// Average of entries in the 7 days up to and including `now`; nil when there are none.
    public static func sevenDayAverage(_ entries: [WeightPoint], now: Date) -> Double? {
        let start = now.addingTimeInterval(-7 * 86_400)
        let recent = entries.filter { $0.date > start && $0.date <= now }
        guard !recent.isEmpty else { return nil }
        return recent.map(\.kg).reduce(0, +) / Double(recent.count)
    }
}

/// Input limits from the product spec.
public enum InputLimits {
    public static let weightKg: ClosedRange<Double> = 0...500
    public static let reps: ClosedRange<Int> = 0...100
    public static func isValid(weight: Double) -> Bool { weightKg.contains(weight) }
    public static func isValid(reps value: Int) -> Bool { reps.contains(value) }
}
