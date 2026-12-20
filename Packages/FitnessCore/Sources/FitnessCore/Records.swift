import Foundation

public struct PersonalRecords: Equatable, Sendable {
    public var heaviestWeight: Double?
    public var bestEstimatedOneRepMax: Double?
    public var bestSetVolume: Double?
    public init(heaviestWeight: Double? = nil, bestEstimatedOneRepMax: Double? = nil, bestSetVolume: Double? = nil) {
        self.heaviestWeight = heaviestWeight; self.bestEstimatedOneRepMax = bestEstimatedOneRepMax; self.bestSetVolume = bestSetVolume
    }
}

public enum RecordsCalculator {
    /// Epley estimate; one rep is the weight itself.
    public static func estimatedOneRepMax(weight: Double, reps: Int) -> Double {
        guard reps > 0 else { return 0 }
        return reps == 1 ? weight : weight * (1 + Double(reps) / 30)
    }

    private static func counted(_ sessions: [SessionPerformance]) -> [(w: Double, r: Int)] {
        sessions.flatMap(\.sets)
            .filter { $0.isLogged && ($0.type == .normal || $0.type == .superset) }
            .map { ($0.weight ?? 0, $0.reps ?? 0) }
    }

    public static func records(from sessions: [SessionPerformance]) -> PersonalRecords {
        let sets = counted(sessions)
        guard !sets.isEmpty else { return PersonalRecords() }
        return PersonalRecords(
            heaviestWeight: sets.map(\.w).max(),
            bestEstimatedOneRepMax: sets.map { estimatedOneRepMax(weight: $0.w, reps: $0.r) }.max(),
            bestSetVolume: sets.map { $0.w * Double($0.r) }.max())
    }

    /// True when the set beats every earlier session on heaviest weight or estimated 1RM.
    public static func isNewRecord(weight: Double, reps: Int, against earlier: [SessionPerformance]) -> Bool {
        guard reps > 0 else { return false }
        let prior = records(from: earlier)
        guard let w = prior.heaviestWeight, let e = prior.bestEstimatedOneRepMax else { return true }
        return weight > w || estimatedOneRepMax(weight: weight, reps: reps) > e
    }
}
