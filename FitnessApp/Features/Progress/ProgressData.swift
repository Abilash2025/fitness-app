import Foundation
import FitnessCore

/// Plain-value helpers that turn stored workouts into numbers for the Progress charts.
enum ProgressData {
    static func volume(_ w: Workout) -> Double {
        WorkoutMath.volume(w.exercises.flatMap { $0.sortedSets.map(\.performance) })
    }

    static func sessions(for exerciseID: UUID, in workouts: [Workout]) -> [SessionPerformance] {
        workouts.compactMap { w in
            let matching = w.exercises.filter { $0.exerciseID == exerciseID }
            guard !matching.isEmpty else { return nil }
            return SessionPerformance(date: w.startedAt, sets: matching.flatMap { $0.sortedSets.map(\.performance) })
        }
    }

    struct ExerciseRecord: Identifiable {
        var id: UUID
        var name: String
        var records: PersonalRecords
        var lastTrained: Date
    }

    /// Records for every exercise you have logged, most recently trained first.
    static func records(in workouts: [Workout]) -> [ExerciseRecord] {
        var names: [UUID: (String, Date)] = [:]
        for w in workouts {
            for we in w.exercises {
                if let old = names[we.exerciseID], old.1 >= w.startedAt { continue }
                names[we.exerciseID] = (we.exerciseName, w.startedAt)
            }
        }
        var out: [ExerciseRecord] = []
        for (id, info) in names {
            let r = RecordsCalculator.records(from: sessions(for: id, in: workouts))
            if r.heaviestWeight == nil { continue }
            out.append(ExerciseRecord(id: id, name: info.0, records: r, lastTrained: info.1))
        }
        return out.sorted { $0.lastTrained > $1.lastTrained }
    }

    /// Exercises that have at least one logged set, for the exercise picker.
    static func trainedExercises(in workouts: [Workout]) -> [(id: UUID, name: String)] {
        records(in: workouts).map { ($0.id, $0.name) }.sorted { $0.name < $1.name }
    }
}
