import SwiftUI
import SwiftData
import Charts
import FitnessCore

struct WeightView: View {
    @Environment(\.modelContext) private var context
    @Query(sort: \WeightEntry.date, order: .reverse) private var entries: [WeightEntry]
    @State private var showAdd = false

    var body: some View {
        List {
            if entries.count >= 2 {
                Section {
                    Chart(entries.reversed(), id: \.id) { e in
                        LineMark(x: .value("Date", e.date), y: .value("kg", e.kg))
                            .foregroundStyle(AppColor.accentPrimary)
                        PointMark(x: .value("Date", e.date), y: .value("kg", e.kg))
                            .foregroundStyle(AppColor.accentPrimary)
                    }
                    .chartYScale(domain: .automatic(includesZero: false))
                    .frame(height: 180)
                    .padding(.vertical, Spacing.s)
                }
                .listRowBackground(AppColor.surface)
            }
            Section("History") {
                if entries.isEmpty {
                    Text("No weight entries yet.").foregroundStyle(AppColor.textSecondary)
                }
                ForEach(entries) { e in
                    HStack {
                        Text(e.date, format: .dateTime.day().month().year()).foregroundStyle(AppColor.textSecondary)
                        Spacer()
                        Text(String(format: "%.1f kg", e.kg)).foregroundStyle(AppColor.textPrimary)
                    }
                }
                .onDelete { idx in
                    for i in idx { context.delete(entries[i]) }
                    try? context.save()
                }
            }
            .listRowBackground(AppColor.surface)
        }
        .scrollContentBackground(.hidden)
        .appBackground()
        .navigationTitle("Weight")
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button { showAdd = true } label: { Image(systemName: "plus") }
                    .accessibilityLabel("Add weight")
            }
        }
        .sheet(isPresented: $showAdd) { AddWeightSheet() }
    }
}

struct AddWeightSheet: View {
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @State private var kg = ""
    @State private var date = Date()
    @State private var error: String?

    var body: some View {
        NavigationStack {
            VStack(alignment: .leading, spacing: Spacing.l) {
                LabeledField(label: "Weight (kg)", placeholder: "75.0", text: $kg)
                DatePicker("Date", selection: $date, in: ...Date.now, displayedComponents: .date)
                    .foregroundStyle(AppColor.textPrimary)
                if let error { Text(error).font(AppFont.caption).foregroundStyle(AppColor.danger) }
                Button("Save") {
                    if ProfileService.addWeight(context: context, kgText: kg, date: date) {
                        dismiss()
                    } else {
                        error = "Enter a weight between 20 and 500 kg."
                    }
                }
                .buttonStyle(PrimaryButtonStyle())
                Spacer()
            }
            .padding(Spacing.l)
            .appBackground()
            .navigationTitle("Log weight")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } } }
        }
        .presentationDetents([.medium])
    }
}
