import SwiftUI
import SwiftData

struct SettingsView: View {
    @Query private var all: [AppSettings]

    var body: some View {
        Group {
            if let s = all.first { Form2(settings: s) } else { Text("Settings unavailable.").foregroundStyle(AppColor.textSecondary) }
        }
        .appBackground()
        .navigationTitle("Settings")
        .navigationBarTitleDisplayMode(.inline)
    }
}

private struct Form2: View {
    @Environment(\.modelContext) private var context
    @Bindable var settings: AppSettings
    @AppStorage("fdcApiKey") private var fdcKey = ""

    var body: some View {
        Form {
            Section {
                Toggle("Suggest targets", isOn: $settings.recommendationsEnabled)
                Stepper("Lowest reps: \(settings.repMin)", value: Binding(get: { settings.repMin },
                        set: { settings.repMin = min($0, settings.repMax - 1) }), in: 1...30)
                Stepper("Top of rep range: \(settings.repMax)", value: Binding(get: { settings.repMax },
                        set: { settings.repMax = max($0, settings.repMin + 1) }), in: 2...40)
                Stepper("Upper body step: \(g(settings.upperBodyIncrementKg)) kg", value: $settings.upperBodyIncrementKg, in: 0.5...10, step: 0.5)
                Stepper("Lower body step: \(g(settings.lowerBodyIncrementKg)) kg", value: $settings.lowerBodyIncrementKg, in: 0.5...20, step: 0.5)
            } header: { Text("Progression") } footer: {
                Text("When you reach the top of the rep range on every set, the weight goes up by the step.")
            }
            Section("Warm-ups") {
                Toggle("Offer warm-up sets", isOn: $settings.warmupSuggestionsEnabled)
                Stepper("Empty bar: \(g(settings.barWeightKg)) kg", value: $settings.barWeightKg, in: 0...30, step: 2.5)
            }
            Section {
                TextField("API key (optional)", text: $fdcKey).textInputAutocapitalization(.never).autocorrectionDisabled()
            } header: { Text("USDA FoodData Central") } footer: {
                Text("Food search works without a key but is limited. A free key from fdc.nal.usda.gov/api-key-signup.html removes most limits. It is stored only on this phone.")
            }
            Section("Rest timer") {
                Stepper("Rest: \(settings.restSeconds) s", value: $settings.restSeconds, in: 15...600, step: 15)
            }
        }
        .scrollContentBackground(.hidden)
        .onChange(of: settings.recommendationsEnabled) { _, _ in try? context.save() }
        .onChange(of: settings.warmupSuggestionsEnabled) { _, _ in try? context.save() }
        .onChange(of: settings.repMin) { _, _ in try? context.save() }
        .onChange(of: settings.repMax) { _, _ in try? context.save() }
        .onChange(of: settings.upperBodyIncrementKg) { _, _ in try? context.save() }
        .onChange(of: settings.lowerBodyIncrementKg) { _, _ in try? context.save() }
        .onChange(of: settings.barWeightKg) { _, _ in try? context.save() }
        .onChange(of: settings.restSeconds) { _, _ in try? context.save() }
    }

    private func g(_ v: Double) -> String { String(format: "%g", v) }
}
