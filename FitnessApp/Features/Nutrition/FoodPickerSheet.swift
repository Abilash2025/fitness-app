import SwiftUI
import SwiftData
import FitnessCore

struct FoodPickerSheet: View {
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @Query(sort: \FoodItem.name) private var foods: [FoodItem]
    let meal: MealType
    let day: Date

    private enum Filter: String, CaseIterable, Identifiable { case recent = "Recent", favourites = "Favourites", all = "All"
        var id: String { rawValue } }

    @State private var filter: Filter = .all
    @State private var query = ""
    @State private var selected: FoodItem?
    @State private var editorFood: FoodItem?
    @State private var showNew = false
    @State private var showUSDA = false

    private var shown: [FoodItem] {
        var list = foods
        switch filter {
        case .recent: list = foods.filter { $0.lastUsedAt != nil }.sorted { ($0.lastUsedAt ?? .distantPast) > ($1.lastUsedAt ?? .distantPast) }
        case .favourites: list = foods.filter(\.isFavorite)
        case .all: break
        }
        let terms = query.lowercased().split(whereSeparator: \.isWhitespace)
        guard !terms.isEmpty else { return list }
        return list.filter { f in
            let hay = (f.name + " " + f.brand).lowercased()
            return terms.allSatisfy { hay.contains($0) }
        }
    }

    var body: some View {
        NavigationStack {
            List {
                Section {
                    Picker("Show", selection: $filter) { ForEach(Filter.allCases) { Text($0.rawValue).tag($0) } }
                        .pickerStyle(.segmented)
                }
                .listRowBackground(Color.clear)

                Section {
                    ForEach(shown) { f in
                        Button { selected = f } label: {
                            HStack {
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(f.name).foregroundStyle(AppColor.textPrimary)
                                    Text(subtitle(f)).font(AppFont.caption).foregroundStyle(AppColor.textSecondary)
                                }
                                Spacer()
                                if f.isFavorite { Image(systemName: "star.fill").foregroundStyle(AppColor.accentEnergy) }
                            }
                        }
                        .swipeActions(edge: .leading) {
                            Button(f.isFavorite ? "Unfavourite" : "Favourite") { f.isFavorite.toggle(); try? context.save() }
                                .tint(AppColor.accentEnergy)
                        }
                        .swipeActions(edge: .trailing) {
                            if f.source != "bundled" {
                                Button("Delete", role: .destructive) { context.delete(f); try? context.save() }
                                Button("Edit") { editorFood = f }.tint(AppColor.accentSecondary)
                            }
                        }
                    }
                    if shown.isEmpty { Text("No foods found.").foregroundStyle(AppColor.textSecondary) }
                }
                .listRowBackground(AppColor.surface)

                Section {
                    Button { showUSDA = true } label: {
                        Label("Search USDA FoodData Central", systemImage: "magnifyingglass")
                    }
                } footer: {
                    Text("Optional. Needs internet. Foods you pick are copied here and work offline afterwards.")
                }
                .listRowBackground(AppColor.surface)
            }
            .scrollContentBackground(.hidden)
            .appBackground()
            .searchable(text: $query, prompt: "Search foods")
            .navigationTitle("Add to \(meal.displayName)")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Close") { dismiss() } }
                ToolbarItem(placement: .primaryAction) { Button { showNew = true } label: { Image(systemName: "plus") }
                    .accessibilityLabel("New custom food") }
            }
            .sheet(item: $selected) { LogFoodSheet(food: $0, meal: meal, day: day, onLogged: { dismiss() }) }
            .sheet(item: $editorFood) { FoodEditorSheet(food: $0) }
            .sheet(isPresented: $showNew) { FoodEditorSheet(food: nil) }
            .sheet(isPresented: $showUSDA) {
                FDCSearchView(meal: meal, day: day, initialQuery: query) { dismiss() }
            }
        }
    }

    private func subtitle(_ f: FoodItem) -> String {
        let per = "\(formatNumber(f.baseQuantity)) \(f.baseUnit.symbol)"
        let brand = f.brand.isEmpty ? "" : "\(f.brand) · "
        return "\(brand)\(Int(f.kcal.rounded())) kcal per \(per)"
    }
}
