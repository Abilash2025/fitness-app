import Foundation

public struct Nutrition: Equatable, Codable, Sendable {
    public var kcal: Double
    public var protein: Double
    public var carbs: Double
    public var fat: Double

    public init(kcal: Double = 0, protein: Double = 0, carbs: Double = 0, fat: Double = 0) {
        self.kcal = kcal; self.protein = protein; self.carbs = carbs; self.fat = fat
    }

    public static let zero = Nutrition()

    public static func + (l: Nutrition, r: Nutrition) -> Nutrition {
        Nutrition(kcal: l.kcal + r.kcal, protein: l.protein + r.protein, carbs: l.carbs + r.carbs, fat: l.fat + r.fat)
    }

    public func scaled(by f: Double) -> Nutrition {
        Nutrition(kcal: kcal * f, protein: protein * f, carbs: carbs * f, fat: fat * f)
    }
}

/// Nutrition values of a food for `baseQuantity` of `baseUnit` (e.g. 165 kcal per 100 g).
public struct FoodBasis: Equatable, Sendable {
    public var baseQuantity: Double
    public var baseUnit: FoodUnit
    public var nutrition: Nutrition
    public var gramsPerPiece: Double?
    public var gramsPerServing: Double?

    public init(baseQuantity: Double, baseUnit: FoodUnit, nutrition: Nutrition,
                gramsPerPiece: Double? = nil, gramsPerServing: Double? = nil) {
        self.baseQuantity = baseQuantity; self.baseUnit = baseUnit; self.nutrition = nutrition
        self.gramsPerPiece = gramsPerPiece; self.gramsPerServing = gramsPerServing
    }
}

public enum NutritionError: Error, Equatable {
    case invalidQuantity
    case invalidBasis
    case incompatibleUnits
}

public enum NutritionCalculator {
    /// Nutrition for `quantity` of `unit`, derived from the food's basis.
    public static func nutrition(for basis: FoodBasis, quantity: Double, unit: FoodUnit) throws -> Nutrition {
        guard quantity.isFinite, quantity >= 0 else { throw NutritionError.invalidQuantity }
        guard basis.baseQuantity.isFinite, basis.baseQuantity > 0 else { throw NutritionError.invalidBasis }
        let factor = try factor(basis: basis, quantity: quantity, unit: unit)
        return basis.nutrition.scaled(by: factor)
    }

    private static func grams(_ q: Double, _ unit: FoodUnit, _ basis: FoodBasis) -> Double? {
        if let g = UnitConverter.toGrams(q, unit: unit) { return g }
        if unit == .piece, let g = basis.gramsPerPiece, g > 0 { return q * g }
        if unit == .serving, let g = basis.gramsPerServing, g > 0 { return q * g }
        return nil
    }

    private static func factor(basis: FoodBasis, quantity: Double, unit: FoodUnit) throws -> Double {
        if unit == basis.baseUnit { return quantity / basis.baseQuantity }
        if let q = grams(quantity, unit, basis), let b = grams(basis.baseQuantity, basis.baseUnit, basis), b > 0 {
            return q / b
        }
        if let converted = UnitConverter.convert(quantity, from: unit, to: basis.baseUnit) {
            return converted / basis.baseQuantity
        }
        throw NutritionError.incompatibleUnits
    }

    public static func total(_ items: [Nutrition]) -> Nutrition {
        items.reduce(.zero, +)
    }

    /// Progress toward a target, clamped to 0...1 for display. A zero target yields 0.
    public static func progress(consumed: Double, target: Double) -> Double {
        guard target > 0, consumed > 0 else { return 0 }
        return min(consumed / target, 1)
    }
}

public extension NutritionCalculator {
    /// Units a food can be logged in: its own unit plus anything that can be related to it
    /// (same family, or pieces/servings when grams per piece or serving are known).
    static func availableUnits(for basis: FoodBasis) -> [FoodUnit] {
        FoodUnit.allCases.filter { (try? nutrition(for: basis, quantity: 1, unit: $0)) != nil }
    }
}
