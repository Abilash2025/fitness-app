import XCTest
import SwiftData
import FitnessCore
@testable import FitnessApp

@MainActor
final class PersistenceTests: XCTestCase {
    func makeContext() throws -> ModelContext {
        ModelContext(try AppSchema.makeContainer(inMemory: true))
    }

    func testSeedInsertsLibraryAndIsIdempotent() throws {
        let ctx = try makeContext()
        XCTAssertTrue(SeedService.seedIfNeeded(context: ctx))
        XCTAssertFalse(SeedService.seedIfNeeded(context: ctx))
        XCTAssertEqual(try ctx.fetchCount(FetchDescriptor<Exercise>()), ExerciseSeed.all.count)
        XCTAssertEqual(try ctx.fetchCount(FetchDescriptor<FoodItem>()), FoodSeed.all.count)
        XCTAssertEqual(try ctx.fetchCount(FetchDescriptor<DailyNutritionTarget>()), 1)
        XCTAssertEqual(try ctx.fetchCount(FetchDescriptor<AppSettings>()), 1)
    }

    func testSeedExercisesHaveMuscles() {
        for e in ExerciseSeed.all { XCTAssertFalse(e.primary.isEmpty, e.name) }
        XCTAssertEqual(Set(ExerciseSeed.all.map(\.name)).count, ExerciseSeed.all.count, "duplicate exercise names")
        XCTAssertEqual(Set(FoodSeed.all.map(\.name)).count, FoodSeed.all.count, "duplicate food names")
    }

    func testDataSurvivesReopeningTheStore() throws {
        let dir = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        let url = dir.appendingPathComponent("test.store")
        defer { try? FileManager.default.removeItem(at: dir) }

        do {
            let ctx = ModelContext(try AppSchema.makeContainer(url: url))
            ctx.insert(UserProfile(name: "Abilash", age: 27, heightCm: 178))
            ctx.insert(WeightEntry(kg: 78.4))
            try ctx.save()
        }
        let ctx2 = ModelContext(try AppSchema.makeContainer(url: url))
        let profiles = try ctx2.fetch(FetchDescriptor<UserProfile>())
        XCTAssertEqual(profiles.first?.name, "Abilash")
        XCTAssertEqual(try ctx2.fetch(FetchDescriptor<WeightEntry>()).first?.kg, 78.4)
    }

    func testDeletingRoutineDoesNotTouchHistory() throws {
        let ctx = try makeContext()
        let exerciseID = UUID()

        let routine = WorkoutRoutine(name: "Push Day")
        let re = RoutineExercise(order: 0, exerciseID: exerciseID, exerciseName: "Bench Press")
        re.sets.append(RoutineSet(order: 0, type: .normal, targetReps: 10))
        routine.exercises.append(re)
        ctx.insert(routine)

        let workout = Workout(name: "Push Day", routineID: routine.id)
        let we = WorkoutExercise(order: 0, exerciseID: exerciseID, exerciseName: "Bench Press")
        let set = WorkoutSet(order: 0)
        set.weight = 40; set.reps = 10; set.isCompleted = true
        we.sets.append(set)
        workout.exercises.append(we)
        ctx.insert(workout)
        try ctx.save()

        // Edit then delete the routine.
        re.exerciseName = "Renamed"
        ctx.delete(routine)
        try ctx.save()

        XCTAssertEqual(try ctx.fetchCount(FetchDescriptor<WorkoutRoutine>()), 0)
        XCTAssertEqual(try ctx.fetchCount(FetchDescriptor<RoutineSet>()), 0, "routine sets should cascade")
        let saved = try ctx.fetch(FetchDescriptor<Workout>())
        XCTAssertEqual(saved.count, 1)
        XCTAssertEqual(saved[0].sortedExercises[0].exerciseName, "Bench Press")
        XCTAssertEqual(saved[0].sortedExercises[0].sortedSets[0].weight, 40)
    }

    func testDeletingWorkoutCascadesToSets() throws {
        let ctx = try makeContext()
        let w = Workout(name: "Test")
        let we = WorkoutExercise(order: 0, exerciseID: UUID(), exerciseName: "Squat")
        we.sets.append(WorkoutSet(order: 0))
        w.exercises.append(we)
        ctx.insert(w)
        try ctx.save()
        ctx.delete(w)
        try ctx.save()
        XCTAssertEqual(try ctx.fetchCount(FetchDescriptor<WorkoutExercise>()), 0)
        XCTAssertEqual(try ctx.fetchCount(FetchDescriptor<WorkoutSet>()), 0)
    }

    func testWorkoutTimerPersistsThroughModel() throws {
        let ctx = try makeContext()
        let start = Date(timeIntervalSince1970: 1_000_000)
        let w = Workout(name: "Timer", startedAt: start)
        var t = w.timer
        t.pause(at: start.addingTimeInterval(60))
        w.timer = t
        ctx.insert(w)
        try ctx.save()
        let loaded = try XCTUnwrap(try ctx.fetch(FetchDescriptor<Workout>()).first)
        XCTAssertEqual(loaded.timer.elapsed(at: start.addingTimeInterval(5000)), 60)
    }

    func testMealEntryStoresCalculatedNutritionAndSurvivesFoodEdit() throws {
        let ctx = try makeContext()
        let food = FoodItem(name: "Chicken", kcal: 165, protein: 31, carbs: 0, fat: 3.6)
        ctx.insert(food)
        let n = try NutritionCalculator.nutrition(for: food.basis, quantity: 200, unit: .gram)
        let entry = MealEntry(mealType: .lunch, foodID: food.id, foodName: food.name, quantity: 200, unit: .gram, nutrition: n)
        ctx.insert(entry)
        try ctx.save()

        food.kcal = 999
        try ctx.save()
        let saved = try XCTUnwrap(try ctx.fetch(FetchDescriptor<MealEntry>()).first)
        XCTAssertEqual(saved.kcal, 330, accuracy: 0.001)
        XCTAssertEqual(saved.mealType, .lunch)
    }

    func testDailyTotalsFollowEditsAndDeletes() throws {
        let ctx = try makeContext()
        let a = MealEntry(mealType: .breakfast, foodID: nil, foodName: "A", quantity: 1, unit: .serving, nutrition: Nutrition(kcal: 200, protein: 10))
        let b = MealEntry(mealType: .dinner, foodID: nil, foodName: "B", quantity: 1, unit: .serving, nutrition: Nutrition(kcal: 300, protein: 20))
        ctx.insert(a); ctx.insert(b)
        try ctx.save()
        func total() throws -> Nutrition {
            NutritionCalculator.total(try ctx.fetch(FetchDescriptor<MealEntry>()).map(\.nutrition))
        }
        XCTAssertEqual(try total().kcal, 500)
        a.kcal = 250
        XCTAssertEqual(try total().kcal, 550)
        ctx.delete(b)
        try ctx.save()
        XCTAssertEqual(try total(), Nutrition(kcal: 250, protein: 10))
    }

    func testTopUpAddsOnlyMissingExercises() throws {
        let ctx = try makeContext()
        SeedService.seedIfNeeded(context: ctx)
        let all = try ctx.fetch(FetchDescriptor<Exercise>())
        let victim = try XCTUnwrap(all.first { $0.name == "Pec Deck" })
        ctx.delete(victim)
        ctx.insert(Exercise(name: "My Custom Move", primary: [.chest], isCustom: true))
        try ctx.save()
        SeedService.seedIfNeeded(context: ctx)   // second launch tops up
        let names = try ctx.fetch(FetchDescriptor<Exercise>()).map(\.name)
        XCTAssertEqual(names.filter { $0 == "Pec Deck" }.count, 1)
        XCTAssertEqual(names.count, ExerciseSeed.all.count + 1)
    }

    func testLibraryHasAboutAHundredExercises() {
        XCTAssertGreaterThanOrEqual(ExerciseSeed.all.count, 95)
    }
}
