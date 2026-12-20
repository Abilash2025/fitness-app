import Foundation
import SwiftData
import FitnessCore

@Model
final class FoodItem {
    @Attribute(.unique) var id: UUID
    var name: String
    var brand: String
    /// Nutrition is stored for `baseQuantity` of `baseUnit`, e.g. 100 g.
    var baseQuantity: Double
    var baseUnitRaw: String
    var kcal: Double
    var protein: Double
    var carbs: Double
    var fat: Double
    var defaultQuantity: Double
    var defaultUnitRaw: String
    var gramsPerPiece: Double?
    var gramsPerServing: Double?
    var isFavorite: Bool
    var lastUsedAt: Date?
    /// "bundled", "custom" or "fdc" (USDA FoodData Central).
    var source: String

    init(name: String, brand: String = "", baseQuantity: Double = 100, baseUnit: FoodUnit = .gram,
         kcal: Double, protein: Double, carbs: Double, fat: Double,
         defaultQuantity: Double? = nil, defaultUnit: FoodUnit? = nil,
         gramsPerPiece: Double? = nil, gramsPerServing: Double? = nil, source: String = "custom") {
        self.id = UUID(); self.name = name; self.brand = brand
        self.baseQuantity = baseQuantity; self.baseUnitRaw = baseUnit.rawValue
        self.kcal = kcal; self.protein = protein; self.carbs = carbs; self.fat = fat
        self.defaultQuantity = defaultQuantity ?? baseQuantity
        self.defaultUnitRaw = (defaultUnit ?? baseUnit).rawValue
        self.gramsPerPiece = gramsPerPiece; self.gramsPerServing = gramsPerServing
        self.isFavorite = false; self.source = source
    }

    var baseUnit: FoodUnit { FoodUnit(rawValue: baseUnitRaw) ?? .gram }
    var defaultUnit: FoodUnit { FoodUnit(rawValue: defaultUnitRaw) ?? baseUnit }

    var basis: FoodBasis {
        FoodBasis(baseQuantity: baseQuantity, baseUnit: baseUnit,
                  nutrition: Nutrition(kcal: kcal, protein: protein, carbs: carbs, fat: fat),
                  gramsPerPiece: gramsPerPiece, gramsPerServing: gramsPerServing)
    }
}

/// A logged food. Nutrition is calculated and stored at log time, so later edits to the food
/// do not rewrite history; editing the entry itself recalculates it.
@Model
final class MealEntry {
    var id: UUID
    var date: Date
    var mealTypeRaw: String
    var foodID: UUID?
    var foodName: String
    var quantity: Double
    var unitRaw: String
    var kcal: Double
    var protein: Double
    var carbs: Double
    var fat: Double

    init(date: Date = .now, mealType: MealType, foodID: UUID?, foodName: String,
         quantity: Double, unit: FoodUnit, nutrition: Nutrition) {
        self.id = UUID(); self.date = date; self.mealTypeRaw = mealType.rawValue
        self.foodID = foodID; self.foodName = foodName
        self.quantity = quantity; self.unitRaw = unit.rawValue
        self.kcal = nutrition.kcal; self.protein = nutrition.protein
        self.carbs = nutrition.carbs; self.fat = nutrition.fat
    }

    var mealType: MealType { MealType(rawValue: mealTypeRaw) ?? .snacks }
    var unit: FoodUnit { FoodUnit(rawValue: unitRaw) ?? .gram }
    var nutrition: Nutrition { Nutrition(kcal: kcal, protein: protein, carbs: carbs, fat: fat) }
}

/// A new row is added whenever targets change, so past days keep the target they had.
@Model
final class DailyNutritionTarget {
    var effectiveFrom: Date
    var kcal: Double
    var protein: Double
    var carbs: Double
    var fat: Double

    init(effectiveFrom: Date = .distantPast, kcal: Double = 2300, protein: Double = 160, carbs: Double = 250, fat: Double = 70) {
        self.effectiveFrom = effectiveFrom; self.kcal = kcal
        self.protein = protein; self.carbs = carbs; self.fat = fat
    }
}
