import XCTest
import SwiftData
import FitnessCore
@testable import FitnessApp

@MainActor
final class WorkoutServiceTests: XCTestCase {
    var ctx: ModelContext!
    override func setUp() async throws { ctx = ModelContext(try AppSchema.makeContainer(inMemory: true)) }

    func makeRoutine() -> (WorkoutRoutine, Exercise) {
        let e = Exercise(name: "Bench", primary: [.chest]); ctx.insert(e)
        let r = RoutineService.create(context: ctx, name: "Push")
        RoutineService.addExercise(r, exercise: e, context: ctx)
        return (r, e)
    }

    func logAll(_ w: Workout, weight: String, reps: String) {
        for we in w.exercises { for s in we.sortedSets { XCTAssertNil(WorkoutService.complete(s, weightText: weight, repsText: reps, context: ctx)) } }
    }

    func testStartCopiesRoutine() {
        let (r, _) = makeRoutine()
        let w = WorkoutService.start(context: ctx, routine: r)
        XCTAssertEqual(w.name, "Push")
        XCTAssertEqual(w.sortedExercises.count, 1)
        XCTAssertEqual(w.sortedExercises[0].sortedSets.map(\.targetReps), [10, 10, 10])
        XCTAssertEqual(w.status, .inProgress)
    }

    func testOnlyOneWorkoutInProgress() {
        let (r, _) = makeRoutine()
        let a = WorkoutService.start(context: ctx, routine: r)
        let b = WorkoutService.start(context: ctx, routine: nil)
        XCTAssertTrue(a === b)
        XCTAssertEqual(try ctx.fetchCount(FetchDescriptor<Workout>()), 1)
    }

    func testValidationAndFallbacks() {
        let w = WorkoutService.start(context: ctx, routine: nil)
        let e = Exercise(name: "Row", primary: [.lats]); ctx.insert(e)
        let we = WorkoutService.addExercise(w, exercise: e, context: ctx)
        let s = we.sortedSets[0]
        XCTAssertNotNil(WorkoutService.complete(s, weightText: "", repsText: "", context: ctx), "nothing to fall back on")
        XCTAssertNotNil(WorkoutService.complete(s, weightText: "501", repsText: "5", context: ctx))
        XCTAssertNotNil(WorkoutService.complete(s, weightText: "50", repsText: "101", context: ctx))
        XCTAssertNotNil(WorkoutService.complete(s, weightText: "50", repsText: "0", context: ctx))
        XCTAssertNotNil(WorkoutService.complete(s, weightText: "50", repsText: "5.5", context: ctx))
        XCTAssertFalse(s.isCompleted)
        XCTAssertNil(WorkoutService.complete(s, weightText: "52,5", repsText: "8", context: ctx))
        XCTAssertEqual(s.weight, 52.5); XCTAssertEqual(s.reps, 8); XCTAssertTrue(s.isCompleted)
        WorkoutService.uncomplete(s, context: ctx)
        XCTAssertFalse(s.isCompleted)
    }

    func testPreviousValuesComeFromLastCompletedWorkout() {
        let (r, _) = makeRoutine()
        let first = WorkoutService.start(context: ctx, routine: r)
        logAll(first, weight: "60", reps: "8")
        _ = WorkoutService.finish(first, context: ctx)
        let second = WorkoutService.start(context: ctx, routine: r)
        let sets = second.sortedExercises[0].sortedSets
        XCTAssertEqual(sets.map(\.previousWeight), [60, 60, 60])
        XCTAssertEqual(sets.map(\.previousReps), [8, 8, 8])
        // The routine asked for 10 reps and only 8 were done, so the engine repeats the target.
        XCTAssertEqual(sets.map(\.targetWeight), [60, 60, 60])
        XCTAssertEqual(sets.map(\.targetReps), [10, 10, 10])
        // empty fields fall back to the target
        XCTAssertNil(WorkoutService.complete(sets[0], weightText: "", repsText: "", context: ctx))
        XCTAssertEqual(sets[0].weight, 60); XCTAssertEqual(sets[0].reps, 10)
    }

    func testEmptyWorkoutHasNoLoggedSets() {
        let (r, _) = makeRoutine()
        let w = WorkoutService.start(context: ctx, routine: r)
        XCTAssertFalse(WorkoutService.hasLoggedSets(w))
        let s = w.sortedExercises[0].sortedSets[0]
        XCTAssertNil(WorkoutService.complete(s, weightText: "50", repsText: "8", context: ctx))
        XCTAssertTrue(WorkoutService.hasLoggedSets(w))
    }

    func testFinishDropsUntickedSetsAndSummarises() {
        let (r, _) = makeRoutine()
        let w = WorkoutService.start(context: ctx, routine: r)
        let sets = w.sortedExercises[0].sortedSets
        XCTAssertNil(WorkoutService.complete(sets[0], weightText: "100", repsText: "5", context: ctx))
        XCTAssertNil(WorkoutService.complete(sets[1], weightText: "100", repsText: "4", context: ctx))
        let sum = WorkoutService.finish(w, context: ctx, now: w.startedAt.addingTimeInterval(1800))
        XCTAssertEqual(w.status, .completed)
        XCTAssertEqual(w.sortedExercises[0].sets.count, 2)
        XCTAssertEqual(try ctx.fetchCount(FetchDescriptor<WorkoutSet>()), 2)
        XCTAssertEqual(sum.setCount, 2)
        XCTAssertEqual(sum.volume, 900)
        XCTAssertEqual(sum.duration, 1800, accuracy: 0.5)
        XCTAssertTrue(sum.records.isEmpty, "first session is a baseline, not a record")
    }

    func testEmptyExercisesAreDroppedOnFinish() {
        let (r, _) = makeRoutine()
        let w = WorkoutService.start(context: ctx, routine: r)
        _ = WorkoutService.finish(w, context: ctx)
        XCTAssertTrue(w.exercises.isEmpty)
        XCTAssertEqual(try ctx.fetchCount(FetchDescriptor<WorkoutExercise>()), 0)
    }

    func testRecordDetectedAgainstHistory() {
        let (r, _) = makeRoutine()
        let a = WorkoutService.start(context: ctx, routine: r)
        logAll(a, weight: "100", reps: "5")
        _ = WorkoutService.finish(a, context: ctx, now: a.startedAt.addingTimeInterval(600))
        let b = WorkoutService.start(context: ctx, routine: r, now: a.startedAt.addingTimeInterval(86_400))
        XCTAssertNil(WorkoutService.complete(b.sortedExercises[0].sortedSets[0], weightText: "105", repsText: "5", context: ctx))
        let sum = WorkoutService.finish(b, context: ctx, now: b.startedAt.addingTimeInterval(600))
        XCTAssertEqual(sum.records, [.init(exerciseName: "Bench", weight: 105, reps: 5)])
    }

    func testDiscardRemovesEverything() {
        let (r, _) = makeRoutine()
        let w = WorkoutService.start(context: ctx, routine: r)
        WorkoutService.discard(w, context: ctx)
        XCTAssertEqual(try ctx.fetchCount(FetchDescriptor<Workout>()), 0)
        XCTAssertEqual(try ctx.fetchCount(FetchDescriptor<WorkoutSet>()), 0)
        XCTAssertNil(WorkoutService.inProgress(context: ctx))
    }

    func testHistorySurvivesRoutineAndExerciseDeletion() throws {
        let (r, e) = makeRoutine()
        let w = WorkoutService.start(context: ctx, routine: r)
        logAll(w, weight: "40", reps: "10")
        _ = WorkoutService.finish(w, context: ctx)
        RoutineService.delete(r, context: ctx)
        ctx.delete(e); try ctx.save()
        let done = WorkoutService.completed(context: ctx)
        XCTAssertEqual(done.count, 1)
        XCTAssertEqual(done[0].sortedExercises[0].exerciseName, "Bench")
        XCTAssertEqual(done[0].sortedExercises[0].sortedSets.count, 3)
    }

    func testAddExerciseOnceAndAddSet() {
        let w = WorkoutService.start(context: ctx, routine: nil)
        let e = Exercise(name: "Curl", primary: [.biceps]); ctx.insert(e)
        let a = WorkoutService.addExercise(w, exercise: e, context: ctx)
        let b = WorkoutService.addExercise(w, exercise: e, context: ctx)
        XCTAssertTrue(a === b)
        WorkoutService.addSet(a, context: ctx)
        XCTAssertEqual(a.sortedSets.map(\.order), [0, 1, 2, 3])
        WorkoutService.removeExercise(w, exercise: e, context: ctx)
        XCTAssertTrue(w.exercises.isEmpty)
    }

    // MARK: Progression wiring

    func finishedSession(_ r: WorkoutRoutine, weight: String, reps: String, at offsetDays: Double = 0) -> Workout {
        let w = WorkoutService.start(context: ctx, routine: r, now: Date(timeIntervalSince1970: 1_000_000 + offsetDays * 86_400))
        logAll(w, weight: weight, reps: reps)
        _ = WorkoutService.finish(w, context: ctx, now: w.startedAt.addingTimeInterval(600))
        return w
    }

    func testTopOfRangeIncreasesWeight() {
        let (r, _) = makeRoutine()
        _ = finishedSession(r, weight: "20", reps: "12")
        let next = WorkoutService.start(context: ctx, routine: r)
        XCTAssertEqual(next.sortedExercises[0].sortedSets.map(\.targetWeight), [22.5, 22.5, 22.5])
        XCTAssertEqual(next.sortedExercises[0].sortedSets.first?.targetReps, 8)
    }

    func testLowerBodyUsesLowerStepAndSettingsApply() {
        let squat = Exercise(name: "Squat", primary: [.quads], isLowerBody: true); ctx.insert(squat)
        let r = RoutineService.create(context: ctx, name: "Legs")
        RoutineService.addExercise(r, exercise: squat, context: ctx)
        _ = finishedSession(r, weight: "100", reps: "12")
        XCTAssertEqual(WorkoutService.start(context: ctx, routine: r).sortedExercises[0].sortedSets[0].targetWeight, 105)
    }

    func testSwitchingSuggestionsOffLeavesRoutineTargets() {
        let settings = AppSettings(); settings.recommendationsEnabled = false; ctx.insert(settings)
        let (r, _) = makeRoutine()
        _ = finishedSession(r, weight: "20", reps: "12")
        let next = WorkoutService.start(context: ctx, routine: r)
        XCTAssertTrue(next.sortedExercises[0].sortedSets.allSatisfy { $0.targetWeight == nil && $0.targetReps == 10 })
        XCTAssertNil(WorkoutService.recommendation(for: next.sortedExercises[0], context: ctx))
    }

    func testRecommendationNeverFillsActualValues() {
        let (r, _) = makeRoutine()
        _ = finishedSession(r, weight: "50", reps: "10")
        let next = WorkoutService.start(context: ctx, routine: r)
        XCTAssertTrue(next.sortedExercises[0].sortedSets.allSatisfy { $0.weight == nil && $0.reps == nil && !$0.isCompleted })
        XCTAssertFalse(WorkoutService.recommendation(for: next.sortedExercises[0], context: ctx)!.reason.isEmpty)
    }

    func testWarmupsInsertedBeforeWorkingSets() {
        let (r, _) = makeRoutine()
        _ = finishedSession(r, weight: "100", reps: "12")   // next target: 102.5 or 105 depending on step
        let next = WorkoutService.start(context: ctx, routine: r)
        let we = next.sortedExercises[0]
        XCTAssertNil(WorkoutService.addWarmups(we, context: ctx))
        let sets = we.sortedSets
        XCTAssertEqual(sets.map(\.order), Array(0..<sets.count))
        XCTAssertEqual(sets.prefix(3).map(\.type), [.warmup, .warmup, .warmup])
        XCTAssertTrue(sets.dropFirst(3).allSatisfy { $0.type == .normal })
        XCTAssertEqual(sets[0].targetReps, 10)
        XCTAssertNotNil(WorkoutService.addWarmups(we, context: ctx), "second call is refused")
    }

    func testWarmupsNeedAWeight() {
        let w = WorkoutService.start(context: ctx, routine: nil)
        let e = Exercise(name: "New", primary: [.chest]); ctx.insert(e)
        XCTAssertNotNil(WorkoutService.addWarmups(WorkoutService.addExercise(w, exercise: e, context: ctx), context: ctx))
    }

    // MARK: Summary lines and editing finished workouts

    func testSummaryListsExercisesAndSets() {
        let (r, _) = makeRoutine()
        let w = WorkoutService.start(context: ctx, routine: r)
        let sets = w.sortedExercises[0].sortedSets
        sets[0].type = .warmup
        XCTAssertNil(WorkoutService.complete(sets[0], weightText: "20", repsText: "10", context: ctx))
        XCTAssertNil(WorkoutService.complete(sets[1], weightText: "60", repsText: "8", context: ctx))
        XCTAssertNil(WorkoutService.complete(sets[2], weightText: "60", repsText: "7", context: ctx))
        let sum = WorkoutService.finish(w, context: ctx)
        XCTAssertEqual(sum.exercises, [.init(name: "Bench", sets: [
            .init(label: "W", weight: 20, reps: 10), .init(label: "1", weight: 60, reps: 8), .init(label: "2", weight: 60, reps: 7)])])
    }

    func testEditFinishedWorkout() throws {
        let (r, _) = makeRoutine()
        let w = WorkoutService.start(context: ctx, routine: r)
        logAll(w, weight: "50", reps: "10")
        _ = WorkoutService.finish(w, context: ctx)
        let we = w.sortedExercises[0]
        let s = we.sortedSets[0]
        XCTAssertNil(WorkoutService.editFinishedSet(s, weightText: "55,5", repsText: "9", context: ctx))
        XCTAssertEqual(s.weight, 55.5); XCTAssertEqual(s.reps, 9)
        XCTAssertNotNil(WorkoutService.editFinishedSet(s, weightText: "", repsText: "9", context: ctx), "no silent fallback when editing")
        XCTAssertNotNil(WorkoutService.editFinishedSet(s, weightText: "600", repsText: "9", context: ctx))
        XCTAssertNotNil(WorkoutService.editFinishedSet(s, weightText: "50", repsText: "0", context: ctx))
        XCTAssertEqual(s.weight, 55.5, "invalid edits change nothing")
        let added = WorkoutService.addFinishedSet(we, context: ctx)
        XCTAssertTrue(added.isCompleted)
        XCTAssertEqual(we.sortedSets.map(\.order), [0, 1, 2, 3])
        WorkoutService.removeFinishedSet(we, added, context: ctx)
        XCTAssertEqual(we.sets.count, 3)
        for set in we.sortedSets { WorkoutService.removeFinishedSet(we, set, context: ctx) }
        XCTAssertTrue(w.exercises.isEmpty, "an exercise with no sets left is removed")
    }

    func testEditedHistoryFeedsNextTargets() {
        let (r, _) = makeRoutine()
        let a = finishedSession(r, weight: "20", reps: "10")
        for s in a.sortedExercises[0].sortedSets { _ = WorkoutService.editFinishedSet(s, weightText: "20", repsText: "12", context: ctx) }
        let next = WorkoutService.start(context: ctx, routine: r)
        XCTAssertEqual(next.sortedExercises[0].sortedSets[0].targetWeight, 22.5)
    }
}
