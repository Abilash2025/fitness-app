import Foundation

public struct WarmupSet: Equatable, Sendable {
    public var weight: Double
    public var reps: Int
    public init(weight: Double, reps: Int) { self.weight = weight; self.reps = reps }
}

public enum WarmupCalculator {
    public static let defaultScheme: [(percent: Double, reps: Int)] = [(0.4, 10), (0.6, 5), (0.8, 3)]

    public static func roundToStep(_ value: Double, step: Double) -> Double {
        guard step > 0 else { return value }
        return (value / step).rounded() * step
    }

    /// Suggested warm-up sets for a working weight. Weights are rounded to `step`,
    /// raised to `minimumWeight` (e.g. an empty bar), and de-duplicated. Anything at or above
    /// the working weight is dropped.
    public static func warmups(workingWeight: Double,
                               scheme: [(percent: Double, reps: Int)] = defaultScheme,
                               step: Double = 2.5,
                               minimumWeight: Double = 0) -> [WarmupSet] {
        guard workingWeight > 0, workingWeight > minimumWeight else { return [] }
        var result: [WarmupSet] = []
        for s in scheme {
            var w = roundToStep(workingWeight * s.percent, step: step)
            w = max(w, minimumWeight)
            guard w > 0, w < workingWeight else { continue }
            if let last = result.last, last.weight == w { continue }
            result.append(WarmupSet(weight: w, reps: s.reps))
        }
        return result
    }
}
