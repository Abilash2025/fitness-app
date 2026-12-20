import XCTest
import SwiftData
import FitnessCore
@testable import FitnessApp

@MainActor
final class ProfileServiceTests: XCTestCase {
    func makeContext() throws -> ModelContext {
        let ctx = ModelContext(try AppSchema.makeContainer(inMemory: true))
        SeedService.seedIfNeeded(context: ctx)
        return ctx
    }

    func testOnboardingCreatesProfileWeightAndTarget() throws {
        let ctx = try makeContext()
        let problems = ProfileService.completeOnboarding(context: ctx, name: " Abilash ", age: "27", heightCm: "178",
                                                         weightKg: "75,5", kcal: 2500, protein: 170, carbs: 280, fat: 75)
        XCTAssertTrue(problems.isEmpty)
        XCTAssertEqual(try ctx.fetch(FetchDescriptor<UserProfile>()).first?.name, "Abilash")
        XCTAssertEqual(try ctx.fetch(FetchDescriptor<WeightEntry>()).first?.kg, 75.5)
        let targets = try ctx.fetch(FetchDescriptor<DailyNutritionTarget>())
        XCTAssertEqual(targets.count, 1, "seeded default is replaced, not duplicated")
        XCTAssertEqual(targets.first?.kcal, 2500)
    }

    func testInvalidOnboardingSavesNothing() throws {
        let ctx = try makeContext()
        let problems = ProfileService.completeOnboarding(context: ctx, name: "", age: "x", heightCm: "10", weightKg: "0",
                                                         kcal: 1, protein: 1, carbs: 1, fat: 1)
        XCTAssertEqual(problems.count, 4)
        XCTAssertEqual(try ctx.fetchCount(FetchDescriptor<UserProfile>()), 0)
        XCTAssertEqual(try ctx.fetchCount(FetchDescriptor<WeightEntry>()), 0)
    }

    func testTargetChangeKeepsHistory() throws {
        let ctx = try makeContext()
        let lastWeek = Date.now.addingTimeInterval(-7 * 86_400)
        ProfileService.setTarget(context: ctx, kcal: 2000, protein: 150, carbs: 200, fat: 60, now: lastWeek)
        ProfileService.setTarget(context: ctx, kcal: 2400, protein: 160, carbs: 260, fat: 70, now: .now)
        let targets = try ctx.fetch(FetchDescriptor<DailyNutritionTarget>())
        XCTAssertEqual(targets.count, 3) // seeded default + two dated changes
        XCTAssertEqual(ProfileService.currentTarget(targets, on: .now)?.kcal, 2400)
        XCTAssertEqual(ProfileService.currentTarget(targets, on: lastWeek.addingTimeInterval(3600))?.kcal, 2000)
    }

    func testAddWeightValidation() throws {
        let ctx = try makeContext()
        XCTAssertTrue(ProfileService.addWeight(context: ctx, kgText: "80.2"))
        XCTAssertFalse(ProfileService.addWeight(context: ctx, kgText: "600"))
        XCTAssertFalse(ProfileService.addWeight(context: ctx, kgText: "abc"))
        XCTAssertEqual(try ctx.fetchCount(FetchDescriptor<WeightEntry>()), 1)
    }
}
