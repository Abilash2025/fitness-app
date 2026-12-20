import SwiftUI
import SwiftData
import FitnessCore

/// Create or edit a custom food. Existing meal entries keep the values they were logged with.
struct FoodEditorSheet: View {
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    let food: FoodItem?

    @State private var name = ""
    @State private var brand = ""
    @State private var baseQuantity = "100"
    @State private var baseUnit: FoodUnit = .gram
    @State private var kcal = ""
    @State private var protein = ""
    @State private var carbs = ""
    @State private var fat = ""
    @State private var gramsPerPiece = ""
    @State private var gramsPerServing = ""
    @State private var problems: [String] = []

    private static let baseUnits: [FoodUnit] = [.gram, .millilitre, .piece, .serving]

    var body: some View {
        NavigationStack {
            Form {
                Section("Food") {
                    TextField("Name", text: $name)
                    TextField("Brand (optional)", text: $brand)
                }
                Section {
                    HStack {
                        Text("Nutrition per")
                        TextField("100", text: $baseQuantity).keyboardType(.decimalPad).multilineTextAlignment(.trailing)
                        Picker("Unit", selection: $baseUnit) { ForEach(Self.baseUnits, id: \.self) { Text($0.symbol).tag($0) } }
                            .pickerStyle(.menu)
                    }
                    numberRow("Calories (kcal)", $kcal)
                    numberRow("Protein (g)", $protein)
                    numberRow("Carbs (g)", $carbs)
                    numberRow("Fat (g)", $fat)
                } header: { Text("Nutrition") }
                Section {
                    if baseUnit == .gram {
                        numberRow("Grams in 1 piece", $gramsPerPiece)
                        numberRow("Grams in 1 serving", $gramsPerServing)
                    }
                } header: { Text("Optional") } footer: {
                    Text("Lets you log this food in pieces or servings as well as grams.")
                }
                ForEach(problems, id: \.self) { problem in Section { Text(problem).foregroundStyle(AppColor.danger) } }
            }
            .scrollContentBackground(.hidden)
            .appBackground()
            .navigationTitle(food == nil ? "New food" : "Edit food")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) { Button("Save", action: save) }
            }
            .onAppear(perform: load)
        }
    }

    private func numberRow(_ label: String, _ text: Binding<String>) -> some View {
        HStack {
            Text(label)
            TextField("0", text: text).keyboardType(.decimalPad).multilineTextAlignment(.trailing)
        }
    }

    private func load() {
        guard let f = food else { return }
        name = f.name; brand = f.brand
        baseQuantity = formatNumber(f.baseQuantity)
        baseUnit = Self.baseUnits.contains(f.baseUnit) ? f.baseUnit : .gram
        kcal = formatNumber(f.kcal); protein = formatNumber(f.protein)
        carbs = formatNumber(f.carbs); fat = formatNumber(f.fat)
        gramsPerPiece = f.gramsPerPiece.map(formatNumber) ?? ""
        gramsPerServing = f.gramsPerServing.map(formatNumber) ?? ""
    }

    private func save() {
        problems = NutritionService.validateFood(name: name, baseQuantity: baseQuantity, kcal: kcal, protein: protein,
                                                 carbs: carbs, fat: fat, gramsPerPiece: gramsPerPiece, gramsPerServing: gramsPerServing)
        guard problems.isEmpty, let q = ProfileValidation.number(baseQuantity), let k = ProfileValidation.number(kcal),
              let p = ProfileValidation.number(protein), let c = ProfileValidation.number(carbs),
              let f = ProfileValidation.number(fat) else { return }
        let piece = baseUnit == .gram ? ProfileValidation.number(gramsPerPiece) : nil
        let serving = baseUnit == .gram ? ProfileValidation.number(gramsPerServing) : nil
        let cleanName = name.trimmingCharacters(in: .whitespacesAndNewlines)
        let cleanBrand = brand.trimmingCharacters(in: .whitespacesAndNewlines)
        if let food {
            food.name = cleanName; food.brand = cleanBrand
            food.baseQuantity = q; food.baseUnitRaw = baseUnit.rawValue
            food.kcal = k; food.protein = p; food.carbs = c; food.fat = f
            food.gramsPerPiece = piece; food.gramsPerServing = serving
            food.defaultQuantity = q; food.defaultUnitRaw = baseUnit.rawValue
        } else {
            context.insert(FoodItem(name: cleanName, brand: cleanBrand, baseQuantity: q, baseUnit: baseUnit,
                                    kcal: k, protein: p, carbs: c, fat: f,
                                    gramsPerPiece: piece, gramsPerServing: serving, source: "custom"))
        }
        try? context.save()
        dismiss()
    }
}
