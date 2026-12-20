import SwiftUI
import SwiftData
import FitnessCore

struct ProfileView: View {
    @Environment(\.modelContext) private var context
    @Query private var profiles: [UserProfile]
    @Query private var targets: [DailyNutritionTarget]

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: Spacing.l) {
                    Text("Profile").font(AppFont.title).foregroundStyle(AppColor.textPrimary)
                    if let profile = profiles.first {
                        ProfileEditor(profile: profile)
                    }
                    TargetsEditor(current: ProfileService.currentTarget(targets))

                    NavigationLink { WeightView() } label: {
                        HStack {
                            Text("Weight history").foregroundStyle(AppColor.textPrimary)
                            Spacer()
                            Image(systemName: "chevron.right").foregroundStyle(AppColor.textTertiary)
                        }
                        .card()
                    }
                    .buttonStyle(.plain)

                    NavigationLink { SettingsView() } label: {
                        HStack {
                            Text("Settings").foregroundStyle(AppColor.textPrimary)
                            Spacer()
                            Image(systemName: "chevron.right").foregroundStyle(AppColor.textTertiary)
                        }
                        .card()
                    }
                    .buttonStyle(.plain)
                }
                .padding(Spacing.l)
            }
            .scrollDismissesKeyboard(.interactively)
            .appBackground()
            .navigationBarHidden(true)
        }
    }
}

private struct ProfileEditor: View {
    @Environment(\.modelContext) private var context
    let profile: UserProfile
    @State private var name = ""
    @State private var age = ""
    @State private var height = ""
    @State private var problems: [String] = []
    @State private var saved = false

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.m) {
            LabeledField(label: "Name", placeholder: "Your name", text: $name, keyboard: .default)
            HStack(spacing: Spacing.m) {
                LabeledField(label: "Age", placeholder: "27", text: $age, keyboard: .numberPad)
                LabeledField(label: "Height (cm)", placeholder: "178", text: $height)
            }
            ForEach(problems, id: \.self) { Text($0).font(AppFont.caption).foregroundStyle(AppColor.danger) }
            Button(saved ? "Saved" : "Save profile") {
                problems = ProfileValidation.validate(name: name, age: age, heightCm: height, weightKg: nil)
                guard problems.isEmpty, let a = ProfileValidation.number(age), let h = ProfileValidation.number(height) else { return }
                profile.name = name.trimmingCharacters(in: .whitespacesAndNewlines)
                profile.age = Int(a); profile.heightCm = h
                try? context.save()
                saved = true
            }
            .buttonStyle(PrimaryButtonStyle())
        }
        .card()
        .onAppear {
            name = profile.name
            age = String(profile.age)
            height = String(format: "%g", profile.heightCm)
        }
        .onChange(of: name) { _, _ in saved = false }
        .onChange(of: age) { _, _ in saved = false }
        .onChange(of: height) { _, _ in saved = false }
    }
}

private struct TargetsEditor: View {
    @Environment(\.modelContext) private var context
    let current: DailyNutritionTarget?
    @State private var kcal = ""
    @State private var protein = ""
    @State private var carbs = ""
    @State private var fat = ""
    @State private var error: String?
    @State private var saved = false

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.m) {
            Text("Daily targets").font(AppFont.heading).foregroundStyle(AppColor.textPrimary)
            LabeledField(label: "Calories (kcal)", placeholder: "2300", text: $kcal)
            HStack(spacing: Spacing.m) {
                LabeledField(label: "Protein (g)", placeholder: "160", text: $protein)
                LabeledField(label: "Carbs (g)", placeholder: "250", text: $carbs)
                LabeledField(label: "Fat (g)", placeholder: "70", text: $fat)
            }
            if let error { Text(error).font(AppFont.caption).foregroundStyle(AppColor.danger) }
            Button(saved ? "Saved" : "Save targets") {
                guard let k = ProfileValidation.number(kcal), let p = ProfileValidation.number(protein),
                      let c = ProfileValidation.number(carbs), let f = ProfileValidation.number(fat),
                      k > 0, p >= 0, c >= 0, f >= 0 else {
                    error = "Enter valid numbers for all four targets."; return
                }
                error = nil
                ProfileService.setTarget(context: context, kcal: k, protein: p, carbs: c, fat: f)
                try? context.save()
                saved = true
            }
            .buttonStyle(PrimaryButtonStyle())
        }
        .card()
        .onAppear {
            guard let t = current else { return }
            kcal = String(format: "%g", t.kcal); protein = String(format: "%g", t.protein)
            carbs = String(format: "%g", t.carbs); fat = String(format: "%g", t.fat)
        }
        .onChange(of: kcal) { _, _ in saved = false }
        .onChange(of: protein) { _, _ in saved = false }
        .onChange(of: carbs) { _, _ in saved = false }
        .onChange(of: fat) { _, _ in saved = false }
    }
}
