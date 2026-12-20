import SwiftUI
import SwiftData
import FitnessCore

struct OnboardingView: View {
    @Environment(\.modelContext) private var context
    @State private var name = ""
    @State private var age = ""
    @State private var height = ""
    @State private var weight = ""
    @State private var kcal = "2300"
    @State private var protein = "160"
    @State private var carbs = "250"
    @State private var fat = "70"
    @State private var problems: [String] = []

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Spacing.l) {
                Text("Welcome").font(AppFont.title).foregroundStyle(AppColor.textPrimary)
                Text("A few details to set up your tracker. Everything stays on this phone.")
                    .font(AppFont.body).foregroundStyle(AppColor.textSecondary)

                VStack(alignment: .leading, spacing: Spacing.m) {
                    LabeledField(label: "Name", placeholder: "Your name", text: $name, keyboard: .default)
                    HStack(spacing: Spacing.m) {
                        LabeledField(label: "Age", placeholder: "27", text: $age, keyboard: .numberPad)
                        LabeledField(label: "Height (cm)", placeholder: "178", text: $height)
                    }
                    LabeledField(label: "Current weight (kg)", placeholder: "75", text: $weight)
                }
                .card()

                VStack(alignment: .leading, spacing: Spacing.m) {
                    Text("Daily targets").font(AppFont.heading).foregroundStyle(AppColor.textPrimary)
                    Text("You can change these any time in Profile.").font(AppFont.caption).foregroundStyle(AppColor.textSecondary)
                    LabeledField(label: "Calories (kcal)", placeholder: "2300", text: $kcal)
                    HStack(spacing: Spacing.m) {
                        LabeledField(label: "Protein (g)", placeholder: "160", text: $protein)
                        LabeledField(label: "Carbs (g)", placeholder: "250", text: $carbs)
                        LabeledField(label: "Fat (g)", placeholder: "70", text: $fat)
                    }
                }
                .card()

                ForEach(problems, id: \.self) { p in
                    Text(p).font(AppFont.caption).foregroundStyle(AppColor.danger)
                }

                Button("Get started", action: submit).buttonStyle(PrimaryButtonStyle())
            }
            .padding(Spacing.l)
        }
        .scrollDismissesKeyboard(.interactively)
        .appBackground()
    }

    private func submit() {
        func num(_ s: String, _ fallback: Double) -> Double { ProfileValidation.number(s) ?? fallback }
        problems = ProfileService.completeOnboarding(
            context: context, name: name, age: age, heightCm: height, weightKg: weight,
            kcal: num(kcal, 2300), protein: num(protein, 160), carbs: num(carbs, 250), fat: num(fat, 70))
    }
}
