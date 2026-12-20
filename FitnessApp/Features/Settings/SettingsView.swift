import SwiftUI
import SwiftData
import UniformTypeIdentifiers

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
    @State private var exportDoc: BackupDocument?
    @State private var showExporter = false
    @State private var showImporter = false
    @State private var pendingRestore: Data?
    @State private var backupMessage: String?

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
            Section {
                Button("Back up to a file") { startExport() }
                Button("Restore from a file") { showImporter = true }
                if let backupMessage { Text(backupMessage).font(AppFont.caption).foregroundStyle(AppColor.textSecondary) }
            } header: { Text("Backup") } footer: {
                Text("A backup holds everything: profile, workouts, routines, exercises, foods, meals and measurements. Save it to Files or iCloud Drive so it survives losing the phone or the 7-day app refresh. Restoring replaces everything now on this phone.")
            }
        }
        .scrollContentBackground(.hidden)
        .fileExporter(isPresented: $showExporter, document: exportDoc, contentType: .json,
                      defaultFilename: BackupService.fileName()) { result in
            switch result {
            case .success: backupMessage = "Backup saved."
            case .failure(let e): backupMessage = "Could not save the backup: \(e.localizedDescription)"
            }
        }
        .fileImporter(isPresented: $showImporter, allowedContentTypes: [.json]) { result in
            readBackup(result)
        }
        .confirmationDialog("Replace everything with this backup?", isPresented: Binding(
            get: { pendingRestore != nil }, set: { if !$0 { pendingRestore = nil } }), titleVisibility: .visible) {
            Button("Replace everything", role: .destructive) { restore() }
            Button("Cancel", role: .cancel) { pendingRestore = nil }
        } message: {
            Text("All current data on this phone is replaced. This can't be undone, so back up first if unsure.")
        }
        .onChange(of: settings.recommendationsEnabled) { _, _ in try? context.save() }
        .onChange(of: settings.warmupSuggestionsEnabled) { _, _ in try? context.save() }
        .onChange(of: settings.repMin) { _, _ in try? context.save() }
        .onChange(of: settings.repMax) { _, _ in try? context.save() }
        .onChange(of: settings.upperBodyIncrementKg) { _, _ in try? context.save() }
        .onChange(of: settings.lowerBodyIncrementKg) { _, _ in try? context.save() }
        .onChange(of: settings.barWeightKg) { _, _ in try? context.save() }
        .onChange(of: settings.restSeconds) { _, _ in try? context.save() }
    }

    private func startExport() {
        do {
            exportDoc = BackupDocument(data: try BackupService.export(context))
            showExporter = true
        } catch {
            backupMessage = "Could not create the backup."
        }
    }

    private func readBackup(_ result: Result<URL, Error>) {
        guard case .success(let url) = result else { return }
        let scoped = url.startAccessingSecurityScopedResource()
        defer { if scoped { url.stopAccessingSecurityScopedResource() } }
        guard let data = try? Data(contentsOf: url) else { backupMessage = "Could not read that file."; return }
        do {
            _ = try BackupService.decode(data)   // check it before asking to replace anything
            pendingRestore = data
        } catch {
            backupMessage = error.localizedDescription
        }
    }

    private func restore() {
        guard let data = pendingRestore else { return }
        pendingRestore = nil
        do {
            try BackupService.restore(data, into: context)
            backupMessage = "Backup restored."
        } catch {
            backupMessage = "Restore failed: \(error.localizedDescription)"
        }
    }

    private func g(_ v: Double) -> String { String(format: "%g", v) }
}
