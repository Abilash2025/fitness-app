import Foundation
import SwiftData
import FitnessCore

struct WorkoutSummary: Equatable {
    struct Record: Equatable { var exerciseName: String; var weight: Double; var reps: Int }
    var name: String
    var duration: TimeInterval
    var exerciseCount: Int
    var setCount: Int
    var volume: Double
    var records: [Record]
    var exercises: [ExerciseLine] = []

    struct SetLine: Equatable { var label: String; var weight: Double; var reps: Int }
    struct ExerciseLine: Equatable { var name: String; var sets: [SetLine] }
}

/// All workout-session edits. Sessions are snapshots: they copy names and values and never
/// point back at routines or library exercises, so later edits cannot change history.
enum WorkoutService {
    static let defaultSetCount = 3

    // MARK: Queries

    static func inProgress(context: ModelContext) -> Workout? {
        let d = FetchDescriptor<Workout>(predicate: #Predicate { $0.statusRaw == "inProgress" },
                                         sortBy: [SortDescriptor(\.startedAt, order: .reverse)])
        return (try? context.fetch(d))?.first
    }

    static func completed(context: ModelContext) -> [Workout] {
        let d = FetchDescriptor<Workout>(predicate: #Predicate { $0.statusRaw == "completed" },
                                         sortBy: [SortDescriptor(\.startedAt, order: .reverse)])
        return (try? context.fetch(d)) ?? []
    }

    /// Completed sessions containing the exercise, most recent first, optionally excluding one workout.
    static func history(for exerciseID: UUID, in pool: [Workout], excluding: Workout? = nil) -> [SessionPerformance] {
        pool.filter { $0.status == .completed && $0 !== excluding }
            .compactMap { w -> SessionPerformance? in
                guard let we = w.exercises.first(where: { $0.exerciseID == exerciseID }) else { return nil }
                return SessionPerformance(date: w.startedAt, sets: we.sortedSets.map(\.performance))
            }
    }

    // MARK: Start

    /// Starts a workout from a routine (or empty). Only one workout can be in progress; it is returned if so.
    @discardableResult
    static func start(context: ModelContext, routine: WorkoutRoutine?, now: Date = .now) -> Workout {
        if let existing = inProgress(context: context) { return existing }
        let w = Workout(name: routine?.name ?? "Workout", routineID: routine?.id, startedAt: now)
        context.insert(w)
        let pool = completed(context: context)
        for re in routine?.sortedExercises ?? [] {
            let we = WorkoutExercise(order: w.exercises.count, exerciseID: re.exerciseID, exerciseName: re.exerciseName, notes: re.notes)
            context.insert(we)
            w.exercises.append(we)
            for rs in re.sortedSets {
                let s = WorkoutSet(order: we.sets.count, type: rs.type)
                s.targetReps = rs.targetReps
                context.insert(s)
                we.sets.append(s)
            }
            refreshPrevious(we, pool: pool)
            applyRecommendation(we, pool: pool, context: context)
        }
        try? context.save()
        return w
    }

    // MARK: Editing an active workout

    @discardableResult
    static func addExercise(_ w: Workout, exercise: Exercise, context: ModelContext) -> WorkoutExercise {
        if let existing = w.exercises.first(where: { $0.exerciseID == exercise.id }) { return existing }
        let we = WorkoutExercise(order: w.exercises.count, exerciseID: exercise.id, exerciseName: exercise.name)
        context.insert(we)
        w.exercises.append(we)
        for i in 0..<defaultSetCount {
            let s = WorkoutSet(order: i)
            context.insert(s)
            we.sets.append(s)
        }
        let pool = completed(context: context)
        refreshPrevious(we, pool: pool)
        applyRecommendation(we, pool: pool, context: context)
        try? context.save()
        return we
    }

    static func removeExercise(_ w: Workout, exercise: Exercise, context: ModelContext) {
        guard let we = w.exercises.first(where: { $0.exerciseID == exercise.id }) else { return }
        removeExercise(w, we, context: context)
    }

    static func removeExercise(_ w: Workout, _ we: WorkoutExercise, context: ModelContext) {
        w.exercises.removeAll { $0 === we }
        context.delete(we)
        for (n, e) in w.sortedExercises.enumerated() { e.order = n }
        try? context.save()
    }

    static func addSet(_ we: WorkoutExercise, context: ModelContext) {
        let last = we.sortedSets.last
        let s = WorkoutSet(order: we.sets.count, type: last?.type ?? .normal)
        s.targetReps = last?.targetReps
        s.targetWeight = last?.targetWeight
        context.insert(s)
        we.sets.append(s)
        refreshPrevious(we, pool: completed(context: context))
        try? context.save()
    }

    static func removeSet(_ we: WorkoutExercise, _ set: WorkoutSet, context: ModelContext) {
        we.sets.removeAll { $0 === set }
        context.delete(set)
        for (n, s) in we.sortedSets.enumerated() { s.order = n }
        try? context.save()
    }

    static func setType(_ set: WorkoutSet, _ type: SetType, context: ModelContext) {
        set.type = type
        if let we = set.workoutExercise { refreshPrevious(we, pool: completed(context: context)) }
        try? context.save()
    }

    /// Fills the "previous" values of every unfinished set from the latest completed session.
    static func refreshPrevious(_ we: WorkoutExercise, pool: [Workout]) {
        let hist = history(for: we.exerciseID, in: pool, excluding: we.workout)
        let sets = we.sortedSets
        let prev = PreviousPerformanceResolver.previousSets(for: sets.map(\.type), history: hist)
        for (s, p) in zip(sets, prev) where !s.isCompleted {
            s.previousWeight = p?.weight
            s.previousReps = p?.reps
        }
    }

    // MARK: Progression

    /// Settings row, or defaults when none is stored yet (nothing is inserted).
    static func settings(context: ModelContext) -> AppSettings {
        (try? context.fetch(FetchDescriptor<AppSettings>()))?.first ?? AppSettings()
    }

    static func isLowerBody(_ exerciseID: UUID, context: ModelContext) -> Bool {
        let d = FetchDescriptor<Exercise>(predicate: #Predicate { $0.id == exerciseID })
        return (try? context.fetch(d))?.first?.isLowerBody ?? false
    }

    /// Next target for an exercise from its completed sessions, or nil with no data or when switched off.
    static func recommendation(exerciseID: UUID, pool: [Workout], excluding: Workout?, context: ModelContext) -> Recommendation? {
        let s = settings(context: context)
        guard s.recommendationsEnabled else { return nil }
        let hist = history(for: exerciseID, in: pool, excluding: excluding)
        return ProgressionEngine.recommend(history: hist, config: s.progressionConfig(lowerBody: isLowerBody(exerciseID, context: context)))
    }

    static func recommendation(for we: WorkoutExercise, context: ModelContext) -> Recommendation? {
        recommendation(exerciseID: we.exerciseID, pool: completed(context: context), excluding: we.workout, context: context)
    }

    /// Writes the suggested weight and reps onto the unfinished working sets. Actual values are never filled in.
    static func applyRecommendation(_ we: WorkoutExercise, pool: [Workout], context: ModelContext) {
        guard let rec = recommendation(exerciseID: we.exerciseID, pool: pool, excluding: we.workout, context: context) else { return }
        for s in we.sets where !s.isCompleted && s.type.isWorking {
            s.targetWeight = rec.weight
            s.targetReps = rec.reps
        }
    }

    /// Inserts warm-up sets before the working sets, based on the first working set's target weight.
    /// Returns a message when nothing was added.
    @discardableResult
    static func addWarmups(_ we: WorkoutExercise, context: ModelContext) -> String? {
        guard !we.sets.contains(where: { $0.type == .warmup }) else { return "Warm-up sets are already there." }
        guard let working = we.sortedSets.first(where: { $0.type.isWorking }),
              let weight = working.targetWeight ?? working.previousWeight, weight > 0 else {
            return "Warm-ups need a working weight. Do this exercise once first, or type a weight into a set."
        }
        let ws = WarmupCalculator.warmups(workingWeight: weight, minimumWeight: settings(context: context).barWeightKg)
        guard !ws.isEmpty else { return "The working weight is too light to need warm-ups." }
        for existing in we.sets { existing.order += ws.count }
        for (i, x) in ws.enumerated() {
            let s = WorkoutSet(order: i, type: .warmup)
            s.targetWeight = x.weight; s.targetReps = x.reps
            context.insert(s)
            we.sets.append(s)
        }
        refreshPrevious(we, pool: completed(context: context))
        try? context.save()
        return nil
    }

    // MARK: Logging a set

    /// Reads typed weight and reps. Empty fields fall back to the target, then to the previous session's values.
    private static func values(_ set: WorkoutSet, weightText: String, repsText: String) -> Result<(Double, Int), ValidationError> {
        let weight: Double
        if let w = ProfileValidation.number(weightText) { weight = w }
        else if weightText.trimmingCharacters(in: .whitespaces).isEmpty, let w = set.targetWeight ?? set.previousWeight { weight = w }
        else { return .failure(.init(message: "Enter a weight.")) }
        let reps: Int
        if let r = ProfileValidation.number(repsText), r == r.rounded() { reps = Int(r) }
        else if repsText.trimmingCharacters(in: .whitespaces).isEmpty, let r = set.targetReps ?? set.previousReps { reps = r }
        else { return .failure(.init(message: "Enter whole reps.")) }
        guard InputLimits.isValid(weight: weight) else { return .failure(.init(message: "Weight must be 0 to 500 kg.")) }
        guard reps >= 1, InputLimits.isValid(reps: reps) else { return .failure(.init(message: "Reps must be 1 to 100.")) }
        return .success((weight, reps))
    }

    struct ValidationError: Error { var message: String }

    /// Marks a set done. Returns an error message, or nil on success.
    @discardableResult
    static func complete(_ set: WorkoutSet, weightText: String, repsText: String, context: ModelContext, now: Date = .now) -> String? {
        switch values(set, weightText: weightText, repsText: repsText) {
        case .failure(let e): return e.message
        case .success(let v):
            set.weight = v.0; set.reps = v.1
            set.isCompleted = true; set.completedAt = now
            try? context.save()
            return nil
        }
    }

    // MARK: Editing a finished workout

    /// Changes the numbers of an already finished set. Both fields must be valid; nothing changes otherwise.
    @discardableResult
    static func editFinishedSet(_ set: WorkoutSet, weightText: String, repsText: String, context: ModelContext) -> String? {
        let w = ProfileValidation.number(weightText), r = ProfileValidation.number(repsText)
        guard w != nil, r != nil else { return "Enter a weight and whole reps." }
        switch values(set, weightText: weightText, repsText: repsText) {
        case .failure(let e): return e.message
        case .success(let v):
            set.weight = v.0; set.reps = v.1
            try? context.save()
            return nil
        }
    }

    /// Adds a finished set to a finished workout, copying the last set of that exercise.
    @discardableResult
    static func addFinishedSet(_ we: WorkoutExercise, context: ModelContext) -> WorkoutSet {
        let last = we.sortedSets.last
        let s = WorkoutSet(order: we.sets.count, type: last?.type ?? .normal)
        s.weight = last?.weight ?? 0; s.reps = last?.reps ?? 1
        s.isCompleted = true; s.completedAt = last?.completedAt ?? .now
        context.insert(s)
        we.sets.append(s)
        try? context.save()
        return s
    }

    /// Removes a set from a finished workout; an exercise left with no sets is removed too.
    static func removeFinishedSet(_ we: WorkoutExercise, _ set: WorkoutSet, context: ModelContext) {
        removeSet(we, set, context: context)
        if we.sets.isEmpty, let w = we.workout { removeExercise(w, we, context: context) }
    }

    static func uncomplete(_ set: WorkoutSet, context: ModelContext) {
        set.isCompleted = false; set.completedAt = nil
        try? context.save()
    }

    // MARK: Finish and discard

    /// Ends the workout. Sets that were never ticked are dropped, as are exercises left with none.
    /// True when at least one set has been ticked. A workout without one is never saved.
    static func hasLoggedSets(_ w: Workout) -> Bool {
        w.exercises.contains { $0.sets.contains { $0.isCompleted } }
    }

    static func finish(_ w: Workout, context: ModelContext, now: Date = .now) -> WorkoutSummary {
        var timer = w.timer
        timer.finish(at: now)
        w.timer = timer
        w.status = .completed
        for we in w.exercises {
            let dropped = we.sets.filter { !$0.isCompleted }
            we.sets.removeAll { !$0.isCompleted }
            dropped.forEach { context.delete($0) }
            for (n, s) in we.sortedSets.enumerated() { s.order = n }
        }
        let empty = w.exercises.filter { $0.sets.isEmpty }
        w.exercises.removeAll { $0.sets.isEmpty }
        empty.forEach { context.delete($0) }
        for (n, e) in w.sortedExercises.enumerated() { e.order = n }
        try? context.save()
        return summary(w, context: context)
    }

    static func summary(_ w: Workout, context: ModelContext) -> WorkoutSummary {
        let pool = completed(context: context)
        let all = w.exercises.flatMap { $0.sortedSets.map(\.performance) }
        var records: [WorkoutSummary.Record] = []
        for we in w.sortedExercises {
            let hist = history(for: we.exerciseID, in: pool, excluding: w)
            if hist.isEmpty { continue }   // a first-ever session is a baseline, not a record
            let best = we.sortedSets
                .filter { $0.isCompleted && $0.type.isWorking && ($0.reps ?? 0) > 0 }
                .filter { RecordsCalculator.isNewRecord(weight: $0.weight ?? 0, reps: $0.reps ?? 0, against: hist) }
                .max { ($0.weight ?? 0) < ($1.weight ?? 0) }
            if let best { records.append(.init(exerciseName: we.exerciseName, weight: best.weight ?? 0, reps: best.reps ?? 0)) }
        }
        return WorkoutSummary(name: w.name, duration: w.timer.elapsed(at: w.endedAt ?? .now),
                              exerciseCount: w.exercises.count, setCount: WorkoutMath.loggedSetCount(all),
                              volume: WorkoutMath.volume(all), records: records, exercises: lines(w))
    }

    /// Exercises and sets as shown in the summary. Warm-ups are labelled W, other types by name.
    static func lines(_ w: Workout) -> [WorkoutSummary.ExerciseLine] {
        w.sortedExercises.map { we in
            var n = 0
            let sets = we.sortedSets.filter { $0.isCompleted }.map { s -> WorkoutSummary.SetLine in
                let label: String
                switch s.type {
                case .warmup: label = "W"
                case .normal: n += 1; label = "\(n)"
                default: n += 1; label = "\(n) \(s.type.displayName)"
                }
                return .init(label: label, weight: s.weight ?? 0, reps: s.reps ?? 0)
            }
            return .init(name: we.exerciseName, sets: sets)
        }
    }

    static func discard(_ w: Workout, context: ModelContext) {
        context.delete(w)
        try? context.save()
    }
}
