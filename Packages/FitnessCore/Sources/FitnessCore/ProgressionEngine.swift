import Foundation

public struct ProgressionConfig: Equatable, Sendable {
    public var repMin: Int
    public var repMax: Int
    public var increment: Double
    public var deloadFactor: Double
    public var roundingStep: Double

    public init(repMin: Int = 8, repMax: Int = 12, increment: Double = 2.5,
                deloadFactor: Double = 0.9, roundingStep: Double = 2.5) {
        self.repMin = repMin; self.repMax = repMax; self.increment = increment
        self.deloadFactor = deloadFactor; self.roundingStep = roundingStep
    }
}

public struct Recommendation: Equatable, Sendable {
    public enum Kind: String, Sendable { case increaseWeight, addRep, repeatTarget, reduceWeight }
    public var weight: Double
    public var reps: Int
    public var kind: Kind
    /// Plain-language explanation shown in the "Why this target?" sheet.
    public var reason: String

    public var text: String { "\(formatWeight(weight)) × \(reps)" }
}

/// Deterministic double-progression: add reps inside the rep range, then add weight and reset reps.
public enum ProgressionEngine {
    /// `history` holds past sessions of ONE exercise (any order). Returns nil when there is no usable data.
    public static func recommend(history: [SessionPerformance], config: ProgressionConfig = ProgressionConfig()) -> Recommendation? {
        let sessions: [[SetPerformance]] = history
            .sorted { $0.date > $1.date }
            .map { $0.sets.filter { $0.type.isWorking && $0.isLogged } }
            .filter { !$0.isEmpty }
        guard let last = sessions.first else { return nil }

        let topWeight = last.compactMap(\.weight).max() ?? 0
        let atTop = last.filter { $0.weight == topWeight }
        let minReps = atTop.compactMap(\.reps).min() ?? 0
        let missed = missedTarget(last)
        let wText = formatWeight(topWeight)

        if minReps >= config.repMax && missed != true {
            let next = topWeight + config.increment
            return Recommendation(
                weight: next, reps: config.repMin, kind: .increaseWeight,
                reason: "You did at least \(config.repMax) reps on every set at \(wText) kg, so add \(formatWeight(config.increment)) kg and start again at \(config.repMin) reps.")
        }

        if missed == false || (missed == nil && minReps >= config.repMin) {
            let reps = min(minReps + 1, config.repMax)
            return Recommendation(
                weight: topWeight, reps: reps, kind: .addRep,
                reason: "You hit your last target at \(wText) kg (lowest set: \(minReps) reps), so aim for one more rep.")
        }

        // Missed the target, or reps fell below the range.
        if sessions.count > 1 {
            let before = sessions[1]
            let beforeMissed = missedTarget(before) == true || (before.compactMap(\.reps).min() ?? 0) < config.repMin
            if beforeMissed {
                let reduced = floorToStep(topWeight * config.deloadFactor, step: config.roundingStep)
                return Recommendation(
                    weight: max(reduced, 0), reps: config.repMin, kind: .reduceWeight,
                    reason: "You missed the target in your last two sessions, so drop to \(formatWeight(max(reduced, 0))) kg and build back up.")
            }
        }
        let targetReps = last.compactMap(\.targetReps).max()
        let reps = min(max(targetReps ?? minReps, config.repMin), config.repMax)
        return Recommendation(
            weight: topWeight, reps: reps, kind: .repeatTarget,
            reason: "You didn't quite reach the last target, so repeat \(wText) kg × \(reps) before progressing.")
    }

    /// nil when no set carried a target; true when any set fell short of its target.
    static func missedTarget(_ sets: [SetPerformance]) -> Bool? {
        var sawTarget = false
        for s in sets {
            if let tr = s.targetReps, let r = s.reps {
                sawTarget = true
                if r < tr { return true }
            }
            if let tw = s.targetWeight, let w = s.weight {
                sawTarget = true
                if w < tw { return true }
            }
        }
        return sawTarget ? false : nil
    }

    static func floorToStep(_ value: Double, step: Double) -> Double {
        guard step > 0 else { return value }
        return (value / step).rounded(.down) * step
    }
}
