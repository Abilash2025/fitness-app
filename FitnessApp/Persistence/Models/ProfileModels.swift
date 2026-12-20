import Foundation
import SwiftData
import FitnessCore

@Model
final class UserProfile {
    var name: String
    var age: Int
    var heightCm: Double
    var createdAt: Date

    init(name: String, age: Int, heightCm: Double, createdAt: Date = .now) {
        self.name = name; self.age = age; self.heightCm = heightCm; self.createdAt = createdAt
    }
}

@Model
final class WeightEntry {
    var id: UUID
    var date: Date
    var kg: Double
    var note: String

    init(date: Date = .now, kg: Double, note: String = "") {
        self.id = UUID(); self.date = date; self.kg = kg; self.note = note
    }
}

@Model
final class BodyMeasurement {
    var id: UUID
    var date: Date
    /// e.g. "waist", "chest", "left arm"
    var kind: String
    var cm: Double

    init(date: Date = .now, kind: String, cm: Double) {
        self.id = UUID(); self.date = date; self.kind = kind; self.cm = cm
    }
}

@Model
final class AppSettings {
    var recommendationsEnabled: Bool
    var warmupSuggestionsEnabled: Bool
    var repMin: Int
    var repMax: Int
    var upperBodyIncrementKg: Double
    var lowerBodyIncrementKg: Double
    var barWeightKg: Double
    var restSeconds: Int
    var didSeed: Bool

    init() {
        recommendationsEnabled = true
        warmupSuggestionsEnabled = true
        repMin = 8
        repMax = 12
        upperBodyIncrementKg = 2.5
        lowerBodyIncrementKg = 5
        barWeightKg = 20
        restSeconds = 90
        didSeed = false
    }
}

extension AppSettings {
    func progressionConfig(lowerBody: Bool) -> ProgressionConfig {
        ProgressionConfig(repMin: repMin, repMax: repMax,
                          increment: lowerBody ? lowerBodyIncrementKg : upperBodyIncrementKg)
    }
}
