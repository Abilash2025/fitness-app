import Foundation
import SwiftData
import FitnessCore

/// All routine edits go through here so ordering stays consistent and is unit-testable.
enum RoutineService {
    static let defaultSetCount = 3
    static let defaultReps = 10

    @discardableResult
    static func create(context: ModelContext, name: String) -> WorkoutRoutine {
        let clean = name.trimmingCharacters(in: .whitespacesAndNewlines)
        let r = WorkoutRoutine(name: clean.isEmpty ? "New routine" : clean)
        context.insert(r)
        try? context.save()
        return r
    }

    @discardableResult
    static func addExercise(_ routine: WorkoutRoutine, exercise: Exercise, context: ModelContext) -> RoutineExercise {
        // An exercise can only be in a routine once; repeated taps return the existing entry.
        if let existing = routine.exercises.first(where: { $0.exerciseID == exercise.id }) { return existing }
        let re = RoutineExercise(order: routine.exercises.count, exerciseID: exercise.id, exerciseName: exercise.name)
        context.insert(re)
        routine.exercises.append(re)
        for i in 0..<defaultSetCount {
            let s = RoutineSet(order: i, type: .normal, targetReps: defaultReps)
            context.insert(s)
            re.sets.append(s)
        }
        try? context.save()
        return re
    }

    static func removeExercise(_ routine: WorkoutRoutine, _ re: RoutineExercise, context: ModelContext) {
        routine.exercises.removeAll { $0 === re }
        context.delete(re)
        renumber(routine)
        try? context.save()
    }

    /// Removes the routine entry for a library exercise, if present.
    static func removeExercise(_ routine: WorkoutRoutine, exercise: Exercise, context: ModelContext) {
        guard let re = routine.exercises.first(where: { $0.exerciseID == exercise.id }) else { return }
        removeExercise(routine, re, context: context)
    }

    /// Moves an exercise up (-1) or down (+1) in the routine.
    static func moveExercise(_ routine: WorkoutRoutine, _ re: RoutineExercise, by offset: Int, context: ModelContext) {
        var list = routine.sortedExercises
        guard let i = list.firstIndex(where: { $0 === re }) else { return }
        let j = i + offset
        guard list.indices.contains(j) else { return }
        list.swapAt(i, j)
        for (n, e) in list.enumerated() { e.order = n }
        try? context.save()
    }

    /// Adds a set copying the type and target of the last one.
    static func addSet(_ re: RoutineExercise, context: ModelContext) {
        let last = re.sortedSets.last
        let s = RoutineSet(order: re.sets.count, type: last?.type ?? .normal, targetReps: last?.targetReps ?? defaultReps)
        context.insert(s)
        re.sets.append(s)
        try? context.save()
    }

    static func removeSet(_ re: RoutineExercise, _ set: RoutineSet, context: ModelContext) {
        re.sets.removeAll { $0 === set }
        context.delete(set)
        for (n, s) in re.sortedSets.enumerated() { s.order = n }
        try? context.save()
    }

    static func setReps(_ set: RoutineSet, _ reps: Int) {
        set.targetReps = min(max(reps, 1), InputLimits.reps.upperBound)
    }

    @discardableResult
    static func duplicate(_ routine: WorkoutRoutine, context: ModelContext) -> WorkoutRoutine {
        let copy = WorkoutRoutine(name: routine.name + " copy", notes: routine.notes)
        context.insert(copy)
        for re in routine.sortedExercises {
            let n = RoutineExercise(order: re.order, exerciseID: re.exerciseID, exerciseName: re.exerciseName, notes: re.notes)
            context.insert(n)
            copy.exercises.append(n)
            for s in re.sortedSets {
                let ns = RoutineSet(order: s.order, type: s.type, targetReps: s.targetReps)
                context.insert(ns)
                n.sets.append(ns)
            }
        }
        try? context.save()
        return copy
    }

    static func delete(_ routine: WorkoutRoutine, context: ModelContext) {
        context.delete(routine)
        try? context.save()
    }

    private static func renumber(_ routine: WorkoutRoutine) {
        for (n, e) in routine.sortedExercises.enumerated() { e.order = n }
    }
}
