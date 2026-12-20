import XCTest
import SwiftData
import FitnessCore
@testable import FitnessApp

@MainActor
final class NutritionServiceTests: XCTestCase {
    var ctx: ModelContext!
    override func setUp() async throws { ctx = ModelContext(try AppSchema.makeContainer(inMemory: true)) }

    func rice() -> FoodItem {
        let f = FoodItem(name: "Rice", kcal: 130, protein: 2.7, carbs: 28, fat: 0.3); ctx.insert(f); return f
    }
    func egg() -> FoodItem {
        let f = FoodItem(name: "Egg", kcal: 143, protein: 13, carbs: 1.1, fat: 9.5, gramsPerPiece: 50); ctx.insert(f); return f
    }

    func testLogScalesAndRemembersFood() throws {
        let f = rice()
        let e = try NutritionService.log(context: ctx, food: f, quantity: 250, unit: .gram, meal: .lunch)
        XCTAssertEqual(e.kcal, 325, accuracy: 0.001)
        XCTAssertEqual(e.foodName, "Rice")
        XCTAssertNotNil(f.lastUsedAt)
        XCTAssertEqual(f.defaultQuantity, 250)
    }

    func testPiecesAndUnitErrors() throws {
        let e = try NutritionService.log(context: ctx, food: egg(), quantity: 2, unit: .piece, meal: .breakfast)
        XCTAssertEqual(e.protein, 13, accuracy: 0.001)
        XCTAssertThrowsError(try NutritionService.log(context: ctx, food: rice(), quantity: 1, unit: .piece, meal: .lunch)) {
            XCTAssertEqual($0 as? NutritionServiceError, .incompatibleUnit)
        }
        for bad in [0.0, -5, 100_001, .nan] {
            XCTAssertThrowsError(try NutritionService.log(context: ctx, food: rice(), quantity: bad, unit: .gram, meal: .lunch))
        }
        XCTAssertEqual(try ctx.fetchCount(FetchDescriptor<MealEntry>()), 1)
    }

    func testEditingFoodDoesNotRewriteHistoryButEditingEntryRecalculates() throws {
        let f = rice()
        let e = try NutritionService.log(context: ctx, food: f, quantity: 100, unit: .gram, meal: .dinner)
        f.kcal = 999
        XCTAssertEqual(e.kcal, 130, accuracy: 0.001)
        try NutritionService.update(e, quantity: 200, unit: .gram, meal: .lunch, context: ctx)
        XCTAssertEqual(e.kcal, 1998, accuracy: 0.001, "uses the food's current values")
        XCTAssertEqual(e.mealType, .lunch)
        try NutritionService.update(e, quantity: 0.1, unit: .kilogram, meal: .lunch, context: ctx)
        XCTAssertEqual(e.kcal, 999, accuracy: 0.001)
    }

    func testEntrySurvivesFoodDeletion() throws {
        let f = rice()
        let e = try NutritionService.log(context: ctx, food: f, quantity: 100, unit: .gram, meal: .lunch)
        ctx.delete(f); try ctx.save()
        try NutritionService.update(e, quantity: 300, unit: .gram, meal: .lunch, context: ctx)
        XCTAssertEqual(e.kcal, 390, accuracy: 0.001)
        XCTAssertThrowsError(try NutritionService.update(e, quantity: 1, unit: .piece, meal: .lunch, context: ctx))
    }

    func testDayTotalsAndRanges() throws {
        let cal = Calendar.current
        let day = Date(timeIntervalSince1970: 1_700_000_000)
        let r = NutritionService.dayRange(day)
        XCTAssertEqual(r.end.timeIntervalSince(r.start), 86_400, accuracy: 3_601)
        let sameDay = day.addingTimeInterval(60)
        XCTAssertEqual(NutritionService.entryDate(for: day, now: sameDay), sameDay, "today uses the current time")
        let past = NutritionService.entryDate(for: day, now: day.addingTimeInterval(10 * 86_400))
        XCTAssertEqual(cal.component(.hour, from: past), 12)
        XCTAssertTrue(cal.isDate(past, inSameDayAs: day))
        let a = try NutritionService.log(context: ctx, food: rice(), quantity: 100, unit: .gram, meal: .lunch, day: day, now: day.addingTimeInterval(10 * 86_400))
        let b = try NutritionService.log(context: ctx, food: egg(), quantity: 100, unit: .gram, meal: .breakfast, day: day, now: day.addingTimeInterval(10 * 86_400))
        XCTAssertEqual(NutritionService.totals([a, b]).kcal, 273, accuracy: 0.001)
    }

    func testFoodValidation() {
        XCTAssertTrue(NutritionService.validateFood(name: "Oats", baseQuantity: "100", kcal: "389", protein: "17", carbs: "66", fat: "7").isEmpty)
        XCTAssertEqual(NutritionService.validateFood(name: "", baseQuantity: "0", kcal: "x", protein: "-1", carbs: "", fat: "5").count, 5)
        XCTAssertEqual(NutritionService.validateFood(name: "A", baseQuantity: "100", kcal: "1", protein: "1", carbs: "1", fat: "1", gramsPerPiece: "0").count, 1)
    }

    func testFDCCopiedOnceAndUsableOffline() throws {
        let fdc = FDCFood(fdcId: 1, name: "Salmon", brand: "", per100g: Nutrition(kcal: 206, protein: 22, carbs: 0, fat: 12))
        let a = NutritionService.addFDC(fdc, context: ctx)
        let b = NutritionService.addFDC(fdc, context: ctx)
        XCTAssertTrue(a === b)
        XCTAssertEqual(a.source, "fdc")
        let e = try NutritionService.log(context: ctx, food: a, quantity: 150, unit: .gram, meal: .dinner)
        XCTAssertEqual(e.kcal, 309, accuracy: 0.001)
    }

    func testPreWorkoutMealCountsInDayTotals() throws {
        let f = rice()
        let pre = try NutritionService.log(context: ctx, food: f, quantity: 100, unit: .gram, meal: .preWorkout)
        let lunch = try NutritionService.log(context: ctx, food: f, quantity: 100, unit: .gram, meal: .lunch)
        XCTAssertEqual(pre.mealType, .preWorkout)
        XCTAssertEqual(NutritionService.totals([pre, lunch]).kcal, 260, accuracy: 0.001)
        // an entry saved by an older version with an unknown meal name falls back safely
        lunch.mealTypeRaw = "somethingOld"
        XCTAssertEqual(lunch.mealType, .snacks)
        try NutritionService.update(pre, quantity: 50, unit: .gram, meal: .breakfast, context: ctx)
        XCTAssertEqual(pre.mealType, .breakfast)
    }
}
