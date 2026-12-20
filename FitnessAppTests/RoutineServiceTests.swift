import XCTest
import SwiftData
import FitnessCore
@testable import FitnessApp

@MainActor
final class RoutineServiceTests: XCTestCase {
    var ctx: ModelContext!
    override func setUp() async throws {
        ctx = ModelContext(try AppSchema.makeContainer(inMemory: true))
    }

    func exercise(_ n: String) -> Exercise {
        let e = Exercise(name: n, primary: [.chest]); ctx.insert(e); return e
    }

    func testAddExerciseCreatesDefaultSets() {
        let r = RoutineService.create(context: ctx, name: "  Push ")
        XCTAssertEqual(r.name, "Push")
        let re = RoutineService.addExercise(r, exercise: exercise("Bench"), context: ctx)
        XCTAssertEqual(re.sortedSets.count, 3)
        XCTAssertEqual(re.sortedSets.map(\.order), [0, 1, 2])
        XCTAssertEqual(re.sortedSets.first?.targetReps, 10)
        XCTAssertEqual(re.exerciseName, "Bench")
    }

    func testEmptyNameGetsDefault() {
        XCTAssertEqual(RoutineService.create(context: ctx, name: "  ").name, "New routine")
    }

    func testMoveAndRemoveKeepOrderContiguous() {
        let r = RoutineService.create(context: ctx, name: "R")
        let a = RoutineService.addExercise(r, exercise: exercise("A"), context: ctx)
        let b = RoutineService.addExercise(r, exercise: exercise("B"), context: ctx)
        let c = RoutineService.addExercise(r, exercise: exercise("C"), context: ctx)
        RoutineService.moveExercise(r, c, by: -1, context: ctx)
        XCTAssertEqual(r.sortedExercises.map(\.exerciseName), ["A", "C", "B"])
        RoutineService.moveExercise(r, a, by: -1, context: ctx)   // already first: no change
        XCTAssertEqual(r.sortedExercises.map(\.exerciseName), ["A", "C", "B"])
        RoutineService.removeExercise(r, c, context: ctx)
        XCTAssertEqual(r.sortedExercises.map(\.exerciseName), ["A", "B"])
        XCTAssertEqual(r.sortedExercises.map(\.order), [0, 1])
        _ = b
        XCTAssertEqual(try ctx.fetchCount(FetchDescriptor<RoutineExercise>()), 2)
        XCTAssertEqual(try ctx.fetchCount(FetchDescriptor<RoutineSet>()), 6, "removed exercise's sets are deleted")
    }

    func testAddRemoveSetAndTypes() {
        let r = RoutineService.create(context: ctx, name: "R")
        let re = RoutineService.addExercise(r, exercise: exercise("A"), context: ctx)
        re.sortedSets.last?.type = .drop
        RoutineService.setReps(re.sortedSets[0], 12)
        RoutineService.addSet(re, context: ctx)
        XCTAssertEqual(re.sortedSets.count, 4)
        XCTAssertEqual(re.sortedSets.last?.type, .drop, "new set copies the last one")
        RoutineService.removeSet(re, re.sortedSets[1], context: ctx)
        XCTAssertEqual(re.sortedSets.map(\.order), [0, 1, 2])
        XCTAssertEqual(re.sortedSets.first?.targetReps, 12)
        RoutineService.setReps(re.sortedSets[0], 500)
        XCTAssertEqual(re.sortedSets[0].targetReps, 100)
        RoutineService.setReps(re.sortedSets[0], 0)
        XCTAssertEqual(re.sortedSets[0].targetReps, 1)
    }

    func testDuplicateIsIndependent() {
        let r = RoutineService.create(context: ctx, name: "Pull")
        let re = RoutineService.addExercise(r, exercise: exercise("Row"), context: ctx)
        re.sortedSets[0].type = .warmup
        let copy = RoutineService.duplicate(r, context: ctx)
        XCTAssertEqual(copy.name, "Pull copy")
        XCTAssertEqual(copy.sortedExercises.first?.sortedSets.first?.type, .warmup)
        copy.sortedExercises.first?.sortedSets[0].type = .normal
        XCTAssertEqual(re.sortedSets[0].type, .warmup)
        RoutineService.delete(r, context: ctx)
        XCTAssertEqual(try ctx.fetchCount(FetchDescriptor<WorkoutRoutine>()), 1)
        XCTAssertEqual(try ctx.fetchCount(FetchDescriptor<RoutineExercise>()), 1)
    }

    func testDeletingLibraryExerciseKeepsRoutine() throws {
        let r = RoutineService.create(context: ctx, name: "R")
        let e = exercise("Gone")
        RoutineService.addExercise(r, exercise: e, context: ctx)
        ctx.delete(e); try ctx.save()
        XCTAssertEqual(r.sortedExercises.first?.exerciseName, "Gone")
    }

    func testAddingSameExerciseTwiceKeepsOneEntry() {
        let r = RoutineService.create(context: ctx, name: "R")
        let e = exercise("Bench")
        let first = RoutineService.addExercise(r, exercise: e, context: ctx)
        let second = RoutineService.addExercise(r, exercise: e, context: ctx)
        RoutineService.addExercise(r, exercise: e, context: ctx)
        XCTAssertTrue(first === second)
        XCTAssertEqual(r.exercises.count, 1)
        XCTAssertEqual(try ctx.fetchCount(FetchDescriptor<RoutineSet>()), 3)
    }

    func testRemoveByLibraryExerciseThenReAdd() throws {
        let r = RoutineService.create(context: ctx, name: "R")
        let a = exercise("A"), b = exercise("B")
        RoutineService.addExercise(r, exercise: a, context: ctx)
        RoutineService.addExercise(r, exercise: b, context: ctx)
        RoutineService.removeExercise(r, exercise: a, context: ctx)
        XCTAssertEqual(r.sortedExercises.map(\.exerciseName), ["B"])
        XCTAssertEqual(r.sortedExercises.first?.order, 0)
        RoutineService.removeExercise(r, exercise: a, context: ctx)   // not present: no-op
        RoutineService.addExercise(r, exercise: a, context: ctx)
        XCTAssertEqual(r.sortedExercises.map(\.exerciseName), ["B", "A"])
    }
}
