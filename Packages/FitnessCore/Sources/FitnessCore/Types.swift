import Foundation

public enum SetType: String, Codable, CaseIterable, Sendable {
    case warmup, normal, drop, superset

    public var displayName: String {
        switch self {
        case .warmup: return "Warm-up"
        case .normal: return "Normal"
        case .drop: return "Drop set"
        case .superset: return "Superset"
        }
    }

    /// Normal and superset sets count as "working" sets for progression.
    public var isWorking: Bool { self == .normal || self == .superset }
}

public enum MealType: String, Codable, CaseIterable, Sendable {
    case preWorkout, breakfast, lunch, dinner, snacks

    public var displayName: String {
        switch self {
        case .preWorkout: return "Pre-workout"
        default: return rawValue.capitalized
        }
    }
}

public enum MuscleGroup: String, Codable, CaseIterable, Sendable {
    case chest, frontDelts, sideDelts, rearDelts, biceps, triceps, forearms
    case abs, obliques, traps, lats, midBack, lowerBack
    case quads, hamstrings, glutes, calves, adductors, abductors

    public var displayName: String {
        switch self {
        case .frontDelts: return "Front delts"
        case .sideDelts: return "Side delts"
        case .rearDelts: return "Rear delts"
        case .midBack: return "Mid back"
        case .lowerBack: return "Lower back"
        default: return rawValue.capitalized
        }
    }
}

public enum FoodUnit: String, Codable, CaseIterable, Sendable {
    case gram, kilogram, millilitre, litre, piece, serving, cup

    public var symbol: String {
        switch self {
        case .gram: return "g"
        case .kilogram: return "kg"
        case .millilitre: return "ml"
        case .litre: return "L"
        case .piece: return "pc"
        case .serving: return "serving"
        case .cup: return "cup"
        }
    }

    public var displayName: String {
        switch self {
        case .gram: return "Grams (g)"
        case .kilogram: return "Kilograms (kg)"
        case .millilitre: return "Millilitres (ml)"
        case .litre: return "Litres (L)"
        case .piece: return "Pieces"
        case .serving: return "Servings"
        case .cup: return "Cups"
        }
    }
}

public func formatWeight(_ value: Double) -> String {
    if value == value.rounded() { return String(Int(value)) }
    return String(format: "%g", (value * 100).rounded() / 100)
}
