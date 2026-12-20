import Foundation
import SwiftData
import FitnessCore

/// Library exercise. Workouts and routines refer to it by id and keep their own name snapshot,
/// so editing or deleting a library entry never changes history.
@Model
final class Exercise {
    @Attribute(.unique) var id: UUID
    var name: String
    var primaryMusclesRaw: [String]
    var secondaryMusclesRaw: [String]
    var equipment: String
    var videoURL: String
    var notes: String
    var isCustom: Bool
    var isLowerBody: Bool

    init(name: String, primary: [MuscleGroup], secondary: [MuscleGroup] = [], equipment: String = "",
         videoURL: String = "", notes: String = "", isCustom: Bool = false, isLowerBody: Bool = false) {
        self.id = UUID()
        self.name = name
        self.primaryMusclesRaw = primary.map(\.rawValue)
        self.secondaryMusclesRaw = secondary.map(\.rawValue)
        self.equipment = equipment
        self.videoURL = videoURL
        self.notes = notes
        self.isCustom = isCustom
        self.isLowerBody = isLowerBody
    }

    var primaryMuscles: [MuscleGroup] { primaryMusclesRaw.compactMap(MuscleGroup.init(rawValue:)) }
    var secondaryMuscles: [MuscleGroup] { secondaryMusclesRaw.compactMap(MuscleGroup.init(rawValue:)) }
}

// MARK: Routines

@Model
final class WorkoutRoutine {
    @Attribute(.unique) var id: UUID
    var name: String
    var notes: String
    var createdAt: Date
    @Relationship(deleteRule: .cascade, inverse: \RoutineExercise.routine)
    var exercises: [RoutineExercise] = []

    init(name: String, notes: String = "") {
        self.id = UUID(); self.name = name; self.notes = notes; self.createdAt = .now
    }

    var sortedExercises: [RoutineExercise] { exercises.sorted { $0.order < $1.order } }
}

@Model
final class RoutineExercise {
    var order: Int
    var exerciseID: UUID
    var exerciseName: String
    var notes: String
    var routine: WorkoutRoutine?
    @Relationship(deleteRule: .cascade, inverse: \RoutineSet.routineExercise)
    var sets: [RoutineSet] = []

    init(order: Int, exerciseID: UUID, exerciseName: String, notes: String = "") {
        self.order = order; self.exerciseID = exerciseID; self.exerciseName = exerciseName; self.notes = notes
    }

    var sortedSets: [RoutineSet] { sets.sorted { $0.order < $1.order } }
}

@Model
final class RoutineSet {
    var order: Int
    var typeRaw: String
    var targetReps: Int?
    var routineExercise: RoutineExercise?

    init(order: Int, type: SetType = .normal, targetReps: Int? = nil) {
        self.order = order; self.typeRaw = type.rawValue; self.targetReps = targetReps
    }

    var type: SetType {
        get { SetType(rawValue: typeRaw) ?? .normal }
        set { typeRaw = newValue.rawValue }
    }
}

// MARK: Workout sessions (history)

enum WorkoutStatus: String, Codable {
    case inProgress, completed, discarded
}

@Model
final class Workout {
    @Attribute(.unique) var id: UUID
    var name: String
    /// Plain id of the routine it was started from. Deliberately not a relationship.
    var routineID: UUID?
    var startedAt: Date
    var endedAt: Date?
    var pausedAt: Date?
    var pausedTotal: Double
    var statusRaw: String
    var notes: String
    @Relationship(deleteRule: .cascade, inverse: \WorkoutExercise.workout)
    var exercises: [WorkoutExercise] = []

    init(name: String, routineID: UUID? = nil, startedAt: Date = .now) {
        self.id = UUID(); self.name = name; self.routineID = routineID
        self.startedAt = startedAt; self.pausedTotal = 0
        self.statusRaw = WorkoutStatus.inProgress.rawValue; self.notes = ""
    }

    var status: WorkoutStatus {
        get { WorkoutStatus(rawValue: statusRaw) ?? .inProgress }
        set { statusRaw = newValue.rawValue }
    }

    var timer: WorkoutTimer {
        get { WorkoutTimer(startedAt: startedAt, endedAt: endedAt, pausedAt: pausedAt, pausedTotal: pausedTotal) }
        set { startedAt = newValue.startedAt; endedAt = newValue.endedAt; pausedAt = newValue.pausedAt; pausedTotal = newValue.pausedTotal }
    }

    var sortedExercises: [WorkoutExercise] { exercises.sorted { $0.order < $1.order } }
}

@Model
final class WorkoutExercise {
    var order: Int
    var exerciseID: UUID
    var exerciseName: String
    var notes: String
    var workout: Workout?
    @Relationship(deleteRule: .cascade, inverse: \WorkoutSet.workoutExercise)
    var sets: [WorkoutSet] = []

    init(order: Int, exerciseID: UUID, exerciseName: String, notes: String = "") {
        self.order = order; self.exerciseID = exerciseID; self.exerciseName = exerciseName; self.notes = notes
    }

    var sortedSets: [WorkoutSet] { sets.sorted { $0.order < $1.order } }
}

@Model
final class WorkoutSet {
    var order: Int
    var typeRaw: String
    /// Recommendation shown when the workout started. Never overwritten by actual values.
    var targetWeight: Double?
    var targetReps: Int?
    var previousWeight: Double?
    var previousReps: Int?
    /// What the user actually did.
    var weight: Double?
    var reps: Int?
    var isCompleted: Bool
    var completedAt: Date?
    var workoutExercise: WorkoutExercise?

    init(order: Int, type: SetType = .normal) {
        self.order = order; self.typeRaw = type.rawValue; self.isCompleted = false
    }

    var type: SetType {
        get { SetType(rawValue: typeRaw) ?? .normal }
        set { typeRaw = newValue.rawValue }
    }

    var performance: SetPerformance {
        SetPerformance(type: type, targetWeight: targetWeight, targetReps: targetReps,
                       weight: weight, reps: reps, isCompleted: isCompleted)
    }
}
