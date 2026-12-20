import Foundation
import SwiftData
import FitnessCore

enum ProfileService {
    /// The target in force on `date`: the latest one whose effectiveFrom is not after it.
    static func currentTarget(_ targets: [DailyNutritionTarget], on date: Date = .now) -> DailyNutritionTarget? {
        targets.filter { $0.effectiveFrom <= date }.max { $0.effectiveFrom < $1.effectiveFrom }
            ?? targets.min { $0.effectiveFrom < $1.effectiveFrom }
    }

    /// Creates the profile, the first weight entry and the first nutrition target.
    /// Returns validation problems instead of saving when input is invalid.
    @discardableResult
    static func completeOnboarding(context: ModelContext, name: String, age: String, heightCm: String, weightKg: String,
                                   kcal: Double, protein: Double, carbs: Double, fat: Double, now: Date = .now) -> [String] {
        let problems = ProfileValidation.validate(name: name, age: age, heightCm: heightCm, weightKg: weightKg)
        guard problems.isEmpty,
              let a = ProfileValidation.number(age), let h = ProfileValidation.number(heightCm),
              let w = ProfileValidation.number(weightKg) else { return problems }
        context.insert(UserProfile(name: name.trimmingCharacters(in: .whitespacesAndNewlines), age: Int(a), heightCm: h))
        context.insert(WeightEntry(date: now, kg: w))
        setTarget(context: context, kcal: kcal, protein: protein, carbs: carbs, fat: fat, now: now, replacingSeed: true)
        try? context.save()
        return []
    }

    /// Records a new target effective from the start of today, so older days keep their old target.
    static func setTarget(context: ModelContext, kcal: Double, protein: Double, carbs: Double, fat: Double, now: Date = .now, replacingSeed: Bool = false) {
        let start = Calendar.current.startOfDay(for: now)
        let existing = (try? context.fetch(FetchDescriptor<DailyNutritionTarget>())) ?? []
        if let sameDay = existing.first(where: { Calendar.current.isDate($0.effectiveFrom, inSameDayAs: start) }) {
            sameDay.kcal = kcal; sameDay.protein = protein; sameDay.carbs = carbs; sameDay.fat = fat
        } else if replacingSeed, existing.count == 1, let only = existing.first, only.effectiveFrom == .distantPast {
            // First real target replaces the seeded default.
            only.kcal = kcal; only.protein = protein; only.carbs = carbs; only.fat = fat
        } else {
            context.insert(DailyNutritionTarget(effectiveFrom: start, kcal: kcal, protein: protein, carbs: carbs, fat: fat))
        }
    }

    /// Adds a weight entry; returns false when the value is invalid.
    @discardableResult
    static func addWeight(context: ModelContext, kgText: String, date: Date = .now, note: String = "") -> Bool {
        guard let kg = ProfileValidation.number(kgText), ProfileValidation.bodyWeightKgRange.contains(kg) else { return false }
        context.insert(WeightEntry(date: date, kg: kg, note: note))
        try? context.save()
        return true
    }
}
