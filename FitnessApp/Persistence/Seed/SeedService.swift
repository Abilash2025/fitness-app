import Foundation
import SwiftData

enum SeedService {
    /// Inserts the exercise library, starter foods, default settings and default targets once.
    /// Safe to call on every launch.
    @discardableResult
    static func seedIfNeeded(context: ModelContext) -> Bool {
        let existing = (try? context.fetch(FetchDescriptor<AppSettings>())) ?? []
        if let settings = existing.first, settings.didSeed {
            topUpExercises(context: context)
            return false
        }

        let settings = existing.first ?? AppSettings()
        if existing.isEmpty { context.insert(settings) }

        let exerciseCount = (try? context.fetchCount(FetchDescriptor<Exercise>())) ?? 0
        if exerciseCount == 0 {
            for e in ExerciseSeed.all {
                context.insert(Exercise(name: e.name, primary: e.primary, secondary: e.secondary,
                                        equipment: e.equipment, isLowerBody: e.lower))
            }
        }

        let foodCount = (try? context.fetchCount(FetchDescriptor<FoodItem>())) ?? 0
        if foodCount == 0 {
            for f in FoodSeed.all {
                context.insert(FoodItem(name: f.name, baseQuantity: 100, baseUnit: f.unit,
                                        kcal: f.kcal, protein: f.protein, carbs: f.carbs, fat: f.fat,
                                        gramsPerPiece: f.gramsPerPiece, gramsPerServing: f.gramsPerServing,
                                        source: "bundled"))
            }
        }

        let targetCount = (try? context.fetchCount(FetchDescriptor<DailyNutritionTarget>())) ?? 0
        if targetCount == 0 { context.insert(DailyNutritionTarget()) }

        settings.didSeed = true
        try? context.save()
        return true
    }

    /// Adds bundled exercises missing from an existing library, matched by name.
    /// Bundled exercises cannot be deleted in the app, so this never brings back something removed on purpose.
    static func topUpExercises(context: ModelContext) {
        let names = Set(((try? context.fetch(FetchDescriptor<Exercise>())) ?? []).map(\.name))
        var added = false
        for e in ExerciseSeed.all where !names.contains(e.name) {
            context.insert(Exercise(name: e.name, primary: e.primary, secondary: e.secondary,
                                    equipment: e.equipment, isLowerBody: e.lower))
            added = true
        }
        if added { try? context.save() }
    }
}
