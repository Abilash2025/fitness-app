import SwiftUI
import SwiftData
import FitnessCore

/// Choose amount and unit for a food, with a live preview. Used to log a new entry or edit an existing one.
struct LogFoodSheet: View {
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss

    private let food: FoodItem?
    private let entry: MealEntry?
    private let day: Date
    private let onLogged: (() -> Void)?

    @State private var quantityText = ""
    @State private var unit: FoodUnit = .gram
    @State private var meal: MealType = .snacks
    @State private var error: String?
    @State private var units: [FoodUnit] = []
    @State private var basis: FoodBasis?
    @State private var title = ""

    init(food: FoodItem, meal: MealType, day: Date, onLogged: (() -> Void)? = nil) {
        self.food = food; self.entry = nil; self.day = day; self.onLogged = onLogged
        _meal = State(initialValue: meal)
    }

    init(entry: MealEntry) {
        self.food = nil; self.entry = entry; self.day = entry.date; self.onLogged = nil
        _meal = State(initialValue: entry.mealType)
    }

    private var quantity: Double? { ProfileValidation.number(quantityText) }

    private var preview: Nutrition? {
        guard let q = quantity, let basis else { return nil }
        return try? NutritionService.nutrition(basis, quantity: q, unit: unit)
    }

    var body: some View {
        NavigationStack {
            Form {
                Section(title) {
                    HStack {
                        TextField("Amount", text: $quantityText).keyboardType(.decimalPad)
                        Picker("Unit", selection: $unit) {
                            ForEach(units, id: \.self) { Text($0.symbol).tag($0) }
                        }
                        .pickerStyle(.menu)
                    }
                    Picker("Meal", selection: $meal) {
                        ForEach(MealType.allCases) { Text($0.displayName).tag($0) }
                    }
                }
                Section("Nutrition") {
                    let n = preview ?? .zero
                    row("Calories", "\(Int(n.kcal.rounded())) kcal")
                    row("Protein", "\(String(format: "%.1f", n.protein)) g")
                    row("Carbs", "\(String(format: "%.1f", n.carbs)) g")
                    row("Fat", "\(String(format: "%.1f", n.fat)) g")
                }
                if let error { Section { Text(error).foregroundStyle(AppColor.danger) } }
            }
            .scrollContentBackground(.hidden)
            .appBackground()
            .navigationTitle(entry == nil ? "Log food" : "Edit entry")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) { Button(entry == nil ? "Log" : "Save", action: save) }
            }
            .onAppear(perform: load)
        }
        .presentationDetents([.medium, .large])
    }

    private func row(_ k: String, _ v: String) -> some View {
        HStack { Text(k).foregroundStyle(AppColor.textSecondary); Spacer(); Text(v).foregroundStyle(AppColor.textPrimary) }
    }

    private func load() {
        if let food {
            title = food.name
            basis = food.basis
            quantityText = formatNumber(food.defaultQuantity)
            unit = food.defaultUnit
        } else if let entry {
            title = entry.foodName
            quantityText = formatNumber(entry.quantity)
            unit = entry.unit
            let id = entry.foodID
            if let id, let f = (try? context.fetch(FetchDescriptor<FoodItem>(predicate: #Predicate { $0.id == id })))?.first {
                basis = f.basis
            } else {
                // Food deleted: allow only units in the same family as the stored entry.
                basis = FoodBasis(baseQuantity: entry.quantity, baseUnit: entry.unit, nutrition: entry.nutrition)
            }
        }
        units = basis.map { NutritionCalculator.availableUnits(for: $0) } ?? [unit]
        if !units.contains(unit), let first = units.first { unit = first }
    }

    private func save() {
        guard let q = quantity else { error = NutritionServiceError.invalidQuantity.message; return }
        do {
            if let food {
                try NutritionService.log(context: context, food: food, quantity: q, unit: unit, meal: meal, day: day)
                onLogged?()
            } else if let entry {
                try NutritionService.update(entry, quantity: q, unit: unit, meal: meal, context: context)
            }
            dismiss()
        } catch let e as NutritionServiceError {
            error = e.message
        } catch {
            self.error = "Could not save."
        }
    }
}
