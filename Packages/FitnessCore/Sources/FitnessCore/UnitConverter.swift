import Foundation

public enum UnitConverter {
    public static let millilitresPerCup = 240.0

    private static func massGrams(_ unit: FoodUnit) -> Double? {
        switch unit {
        case .gram: return 1
        case .kilogram: return 1000
        default: return nil
        }
    }

    private static func volumeMl(_ unit: FoodUnit) -> Double? {
        switch unit {
        case .millilitre: return 1
        case .litre: return 1000
        case .cup: return millilitresPerCup
        default: return nil
        }
    }

    public static func isMass(_ unit: FoodUnit) -> Bool { massGrams(unit) != nil }
    public static func isVolume(_ unit: FoodUnit) -> Bool { volumeMl(unit) != nil }

    /// Converts within the mass family (g, kg) or the volume family (ml, L, cup).
    /// Never converts between mass and volume (no density guessing). Returns nil when impossible.
    public static func convert(_ amount: Double, from: FoodUnit, to: FoodUnit) -> Double? {
        if from == to { return amount }
        if let f = massGrams(from), let t = massGrams(to) { return amount * f / t }
        if let f = volumeMl(from), let t = volumeMl(to) { return amount * f / t }
        return nil
    }

    public static func toGrams(_ amount: Double, unit: FoodUnit) -> Double? {
        guard let f = massGrams(unit) else { return nil }
        return amount * f
    }
}
