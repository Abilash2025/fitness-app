import Foundation
import SwiftData
import FitnessCore

enum NutritionServiceError: Error, Equatable {
    case invalidQuantity
    case incompatibleUnit
    var message: String {
        switch self {
        case .invalidQuantity: return "Enter an amount above 0 (up to 100,000)."
        case .incompatibleUnit: return "This food can't be measured in that unit."
        }
    }
}

enum NutritionService {
    static let maxQuantity = 100_000.0

    // MARK: Days

    static func dayRange(_ date: Date, calendar: Calendar = .current) -> (start: Date, end: Date) {
        let start = calendar.startOfDay(for: date)
        return (start, calendar.date(byAdding: .day, value: 1, to: start) ?? start.addingTimeInterval(86_400))
    }

    /// Timestamp for a meal logged on `day`: now when that is today, otherwise midday of that day.
    static func entryDate(for day: Date, now: Date = .now, calendar: Calendar = .current) -> Date {
        if calendar.isDate(day, inSameDayAs: now) { return now }
        return calendar.date(bySettingHour: 12, minute: 0, second: 0, of: day) ?? day
    }

    static func totals(_ entries: [MealEntry]) -> Nutrition {
        NutritionCalculator.total(entries.map(\.nutrition))
    }

    // MARK: Logging

    /// Logs a food; the nutrition is calculated now and stored on the entry.
    @discardableResult
    static func log(context: ModelContext, food: FoodItem, quantity: Double, unit: FoodUnit, meal: MealType,
                    day: Date = .now, now: Date = .now) throws -> MealEntry {
        let n = try nutrition(food.basis, quantity: quantity, unit: unit)
        let entry = MealEntry(date: entryDate(for: day, now: now), mealType: meal, foodID: food.id, foodName: food.name,
                              quantity: quantity, unit: unit, nutrition: n)
        context.insert(entry)
        food.lastUsedAt = now
        food.defaultQuantity = quantity
        food.defaultUnitRaw = unit.rawValue
        try? context.save()
        return entry
    }

    /// Changes amount, unit or meal of an entry and recalculates its nutrition.
    /// Uses the food's current values; if the food was deleted, scales the entry's own stored values.
    static func update(_ entry: MealEntry, quantity: Double, unit: FoodUnit, meal: MealType, context: ModelContext) throws {
        let food = entry.foodID.flatMap { id in
            (try? context.fetch(FetchDescriptor<FoodItem>(predicate: #Predicate { $0.id == id })))?.first
        }
        let n: Nutrition
        if let food {
            n = try nutrition(food.basis, quantity: quantity, unit: unit)
        } else {
            guard quantity.isFinite, quantity > 0, quantity <= maxQuantity else { throw NutritionServiceError.invalidQuantity }
            guard entry.quantity > 0, let converted = UnitConverter.convert(quantity, from: unit, to: entry.unit) else {
                throw NutritionServiceError.incompatibleUnit
            }
            n = entry.nutrition.scaled(by: converted / entry.quantity)
        }
        entry.quantity = quantity; entry.unitRaw = unit.rawValue; entry.mealTypeRaw = meal.rawValue
        entry.kcal = n.kcal; entry.protein = n.protein; entry.carbs = n.carbs; entry.fat = n.fat
        try? context.save()
    }

    static func delete(_ entry: MealEntry, context: ModelContext) {
        context.delete(entry)
        try? context.save()
    }

    static func nutrition(_ basis: FoodBasis, quantity: Double, unit: FoodUnit) throws -> Nutrition {
        guard quantity.isFinite, quantity > 0, quantity <= maxQuantity else { throw NutritionServiceError.invalidQuantity }
        do { return try NutritionCalculator.nutrition(for: basis, quantity: quantity, unit: unit) }
        catch { throw NutritionServiceError.incompatibleUnit }
    }

    // MARK: Foods

    /// Problems with a custom food form, empty when valid.
    static func validateFood(name: String, baseQuantity: String, kcal: String, protein: String, carbs: String, fat: String,
                             gramsPerPiece: String = "", gramsPerServing: String = "") -> [String] {
        var p: [String] = []
        if name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty { p.append("Enter a name.") }
        if let q = ProfileValidation.number(baseQuantity), q > 0, q <= 10_000 {} else { p.append("Amount per serving must be above 0.") }
        for (label, text) in [("Calories", kcal), ("Protein", protein), ("Carbs", carbs), ("Fat", fat)] {
            if let v = ProfileValidation.number(text), v >= 0, v <= 10_000 {} else { p.append("\(label) must be a number from 0 to 10,000.") }
        }
        for (label, text) in [("Grams per piece", gramsPerPiece), ("Grams per serving", gramsPerServing)]
        where !text.trimmingCharacters(in: .whitespaces).isEmpty {
            if let v = ProfileValidation.number(text), v > 0, v <= 10_000 {} else { p.append("\(label) must be above 0.") }
        }
        return p
    }

    /// Copies a FoodData Central result into the local list (nutrition per 100 g). Re-using an existing copy.
    @discardableResult
    static func addFDC(_ f: FDCFood, context: ModelContext) -> FoodItem {
        let existing = (try? context.fetch(FetchDescriptor<FoodItem>(predicate: #Predicate { $0.source == "fdc" }))) ?? []
        if let match = existing.first(where: { $0.name == f.name && $0.brand == f.brand }) { return match }
        let item = FoodItem(name: f.name, brand: f.brand, baseQuantity: 100, baseUnit: .gram,
                            kcal: f.per100g.kcal, protein: f.per100g.protein, carbs: f.per100g.carbs, fat: f.per100g.fat,
                            source: "fdc")
        context.insert(item)
        try? context.save()
        return item
    }
}
