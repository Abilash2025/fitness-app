import Foundation

/// A plain-value view of one set, used by the pure domain logic.
public struct SetPerformance: Equatable, Sendable {
    public var type: SetType
    public var targetWeight: Double?
    public var targetReps: Int?
    public var weight: Double?
    public var reps: Int?
    public var isCompleted: Bool

    public init(type: SetType, targetWeight: Double? = nil, targetReps: Int? = nil,
                weight: Double? = nil, reps: Int? = nil, isCompleted: Bool) {
        self.type = type; self.targetWeight = targetWeight; self.targetReps = targetReps
        self.weight = weight; self.reps = reps; self.isCompleted = isCompleted
    }

    /// Completed with usable numbers.
    public var isLogged: Bool {
        guard isCompleted, let w = weight, let r = reps else { return false }
        return w >= 0 && r > 0
    }
}

public struct SessionPerformance: Equatable, Sendable {
    public var date: Date
    public var sets: [SetPerformance]
    public init(date: Date, sets: [SetPerformance]) { self.date = date; self.sets = sets }
}

public struct PreviousSet: Equatable, Sendable {
    public var weight: Double
    public var reps: Int
    public init(weight: Double, reps: Int) { self.weight = weight; self.reps = reps }
    public var text: String { "\(formatWeight(weight)) × \(reps)" }
}

public enum PreviousPerformanceResolver {
    /// For each set in the new workout (given by its type, in order), find the matching set
    /// from the most recent session with logged sets for the same exercise.
    /// Warm-ups match warm-ups; every other type matches the working sets by position.
    /// If the old session had fewer sets, the last one is used. Never-logged data yields nil.
    public static func previousSets(for types: [SetType], history: [SessionPerformance]) -> [PreviousSet?] {
        let latest = history
            .sorted { $0.date > $1.date }
            .first { $0.sets.contains { $0.isLogged } }
        guard let latest else { return types.map { _ in nil } }

        func prev(_ s: SetPerformance) -> PreviousSet { PreviousSet(weight: s.weight ?? 0, reps: s.reps ?? 0) }
        let logged = latest.sets.filter { $0.isLogged }
        let warm = logged.filter { $0.type == .warmup }.map(prev)
        let work = logged.filter { $0.type != .warmup }.map(prev)

        var wi = 0, ki = 0
        var out: [PreviousSet?] = []
        for t in types {
            if t == .warmup {
                out.append(wi < warm.count ? warm[wi] : warm.last)
                wi += 1
            } else {
                out.append(ki < work.count ? work[ki] : work.last)
                ki += 1
            }
        }
        return out
    }
}
