import XCTest
import SwiftData
import FitnessCore
@testable import FitnessApp

@MainActor
final class BackupServiceTests: XCTestCase {
    func makeContext() throws -> ModelContext { ModelContext(try AppSchema.makeContainer(inMemory: true)) }

    func populate(_ ctx: ModelContext) {
        ctx.insert(UserProfile(name: "A", age: 30, heightCm: 180))
        ctx.insert(AppSettings())
        ctx.insert(WeightEntry(kg: 80, note: "morning"))
        ctx.insert(BodyMeasurement(kind: "waist", cm: 82))
        let e = Exercise(name: "Bench", primary: [.chest], secondary: [.triceps], equipment: "Barbell", isCustom: true)
        ctx.insert(e)
        let r = RoutineService.create(context: ctx, name: "Push")
        RoutineService.addExercise(r, exercise: e, context: ctx)
        let w = WorkoutService.start(context: ctx, routine: r)
        for s in w.sortedExercises[0].sortedSets { _ = WorkoutService.complete(s, weightText: "60", repsText: "8", context: ctx) }
        _ = WorkoutService.finish(w, context: ctx)
        let f = FoodItem(name: "Rice", kcal: 130, protein: 2.7, carbs: 28, fat: 0.3)
        f.isFavorite = true
        ctx.insert(f)
        ctx.insert(MealEntry(mealType: .preWorkout, foodID: f.id, foodName: "Rice", quantity: 200, unit: .gram,
                             nutrition: Nutrition(kcal: 260, protein: 5.4, carbs: 56, fat: 0.6)))
        ctx.insert(DailyNutritionTarget(kcal: 2500))
        try? ctx.save()
    }

    func testRoundTripKeepsEverything() throws {
        let a = try makeContext()
        populate(a)
        let data = try BackupService.export(a)

        let b = try makeContext()
        // Pre-existing data in the destination must be replaced, not merged.
        b.insert(WeightEntry(kg: 99)); b.insert(Exercise(name: "Old", primary: [.lats]))
        try b.save()
        try BackupService.restore(data, into: b)

        let again = try BackupService.snapshot(b)
        let original = try BackupService.snapshot(a)
        XCTAssertEqual(again.weights.map(\.kg), [80])
        XCTAssertEqual(again.exercises.map(\.name), ["Bench"])
        XCTAssertEqual(again.workouts.count, 1)
        XCTAssertEqual(again.workouts[0].exercises[0].sets.filter(\.isCompleted).count, original.workouts[0].exercises[0].sets.count)
        XCTAssertEqual(again.workouts[0].exercises[0].sets[0].weight, 60)
        XCTAssertEqual(again.routines[0].exercises[0].sets.count, 3)
        XCTAssertEqual(again.meals.first?.mealType, "preWorkout")
        XCTAssertEqual(again.foods.first?.isFavorite, true)
        XCTAssertEqual(again.measurements.first?.kind, "waist")
        XCTAssertEqual(again.targets.first?.kcal, 2500)
        XCTAssertEqual(again.workouts[0].id, original.workouts[0].id)
        XCTAssertEqual(try b.fetch(FetchDescriptor<AppSettings>()).count, 1)
        XCTAssertTrue(try b.fetch(FetchDescriptor<AppSettings>())[0].didSeed)
    }

    func testBadFileChangesNothing() throws {
        let ctx = try makeContext()
        populate(ctx)
        XCTAssertThrowsError(try BackupService.restore(Data("hello".utf8), into: ctx))
        let wrong = Data(#"{"format":"something-else","version":1}"#.utf8)
        XCTAssertThrowsError(try BackupService.restore(wrong, into: ctx))
        let newer = Data(#"{"format":"fitness-app-backup","version":99}"#.utf8)
        XCTAssertThrowsError(try BackupService.restore(newer, into: ctx)) { e in
            guard case BackupError.newerVersion(99) = e else { return XCTFail("\(e)") }
        }
        let truncated = Data(#"{"format":"fitness-app-backup","version":1,"weights":[{"id":"x"}]}"#.utf8)
        XCTAssertThrowsError(try BackupService.restore(truncated, into: ctx))
        XCTAssertEqual(try ctx.fetch(FetchDescriptor<WeightEntry>()).count, 1)
        XCTAssertEqual(try ctx.fetch(FetchDescriptor<Workout>()).count, 1)
    }
}
