import SwiftUI
import SwiftData
import FitnessCore

/// Food list in the style of Cronometer: search bar with filter, All / Favorites / Custom tabs,
/// and rows showing the food name, its usual serving and where the data comes from.
struct FoodPickerSheet: View {
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @Query(sort: \FoodItem.name) private var foods: [FoodItem]
    let meal: MealType
    let day: Date

    private enum Tab: String, CaseIterable, Identifiable { case all = "All", favorites = "Favorites", custom = "Custom"
        var id: String { rawValue } }
    private enum SourceFilter: String, CaseIterable, Identifiable {
        case any = "All sources", starter = "Starter list", usda = "USDA", custom = "Custom"
        var id: String { rawValue }
    }

    @State private var tab: Tab = .all
    @State private var sourceFilter: SourceFilter = .any
    @State private var query = ""
    @State private var selected: FoodItem?
    @State private var editorFood: FoodItem?
    @State private var showNew = false
    @State private var showUSDA = false

    private var shown: [FoodItem] {
        var list = foods
        switch tab {
        case .all: break
        case .favorites: list = list.filter(\.isFavorite)
        case .custom: list = list.filter { $0.source == "custom" }
        }
        switch sourceFilter {
        case .any: break
        case .starter: list = list.filter { $0.source == "bundled" }
        case .usda: list = list.filter { $0.source == "fdc" }
        case .custom: list = list.filter { $0.source == "custom" }
        }
        let terms = query.lowercased().split(whereSeparator: \.isWhitespace)
        if !terms.isEmpty {
            list = list.filter { f in
                let hay = (f.name + " " + f.brand).lowercased()
                return terms.allSatisfy { hay.contains($0) }
            }
        }
        // Foods you used recently come first, then the rest alphabetically.
        return list.sorted {
            switch ($0.lastUsedAt, $1.lastUsedAt) {
            case let (a?, b?): return a > b
            case (_?, nil): return true
            case (nil, _?): return false
            default: return $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending
            }
        }
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                header
                List {
                    ForEach(shown) { f in row(f) }
                    if shown.isEmpty {
                        Text(tab == .favorites ? "No favorites yet. Swipe a food right to add one." : "No foods found.")
                            .foregroundStyle(AppColor.textSecondary).listRowBackground(Color.clear)
                    }
                    Section {
                        Button { showUSDA = true } label: {
                            Label(query.isEmpty ? "Search USDA FoodData Central" : "Search USDA for “\(query)”", systemImage: "magnifyingglass")
                                .foregroundStyle(AppColor.accentPrimary)
                        }
                        Button { showNew = true } label: {
                            Label("Create custom food", systemImage: "plus.circle").foregroundStyle(AppColor.accentPrimary)
                        }
                    } footer: {
                        Text("USDA search is optional and needs internet. Foods you pick are copied here and work offline afterwards.")
                            .font(AppFont.caption).foregroundStyle(AppColor.textTertiary)
                    }
                    .listRowBackground(Color.clear)
                }
                .listStyle(.plain)
                .scrollContentBackground(.hidden)
            }
            .appBackground()
            .navigationBarHidden(true)
            .sheet(item: $selected) { LogFoodSheet(food: $0, meal: meal, day: day, onLogged: { dismiss() }) }
            .sheet(item: $editorFood) { FoodEditorSheet(food: $0) }
            .sheet(isPresented: $showNew) { FoodEditorSheet(food: nil) }
            .sheet(isPresented: $showUSDA) { FDCSearchView(meal: meal, day: day, initialQuery: query) { dismiss() } }
        }
    }

    // MARK: Pieces

    private var header: some View {
        VStack(spacing: Spacing.m) {
            HStack(spacing: Spacing.m) {
                Button { dismiss() } label: {
                    Image(systemName: "xmark").font(.system(size: 18, weight: .semibold)).foregroundStyle(AppColor.textPrimary)
                }
                .accessibilityLabel("Close")
                HStack(spacing: Spacing.s) {
                    Image(systemName: "magnifyingglass").foregroundStyle(AppColor.textSecondary)
                    TextField("Search all foods…", text: $query)
                        .textInputAutocapitalization(.never).autocorrectionDisabled()
                        .foregroundStyle(AppColor.textPrimary)
                    Menu {
                        Picker("Source", selection: $sourceFilter) {
                            ForEach(SourceFilter.allCases) { Text($0.rawValue).tag($0) }
                        }
                    } label: {
                        Image(systemName: "line.3.horizontal.decrease.circle")
                            .font(.system(size: 22))
                            .foregroundStyle(sourceFilter == .any ? AppColor.textSecondary : AppColor.accentEnergy)
                    }
                    .accessibilityLabel("Filter by source")
                }
                .padding(.horizontal, Spacing.m).padding(.vertical, 10)
                .background(AppColor.surfaceRaised, in: Capsule())
            }
            HStack(spacing: 0) {
                ForEach(Tab.allCases) { t in
                    Button { tab = t } label: {
                        Text(t.rawValue).font(.system(size: 16, weight: .semibold))
                            .foregroundStyle(tab == t ? AppColor.background : AppColor.textPrimary)
                            .frame(maxWidth: .infinity).padding(.vertical, 9)
                            .background(tab == t ? AppColor.textPrimary : .clear, in: Capsule())
                    }
                }
            }
            .padding(3)
            .background(AppColor.surface, in: Capsule())
        }
        .padding(.horizontal, Spacing.l).padding(.vertical, Spacing.m)
    }

    private func row(_ f: FoodItem) -> some View {
        Button { selected = f } label: {
            HStack(alignment: .center, spacing: Spacing.m) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(title(f)).font(.system(size: 17, weight: .semibold)).foregroundStyle(AppColor.textPrimary)
                        .multilineTextAlignment(.leading)
                    Text(serving(f)).font(.system(size: 15)).foregroundStyle(AppColor.textSecondary)
                }
                Spacer(minLength: Spacing.s)
                if f.isFavorite { Image(systemName: "star.fill").font(.system(size: 12)).foregroundStyle(AppColor.accentEnergy) }
                Text(sourceLabel(f)).font(.system(size: 15)).foregroundStyle(AppColor.textSecondary)
            }
            .padding(.vertical, 4)
            .contentShape(Rectangle())
        }
        .listRowBackground(Color.clear)
        .listRowSeparatorTint(AppColor.border)
        .swipeActions(edge: .leading) {
            Button(f.isFavorite ? "Unfavorite" : "Favorite") { f.isFavorite.toggle(); try? context.save() }
                .tint(AppColor.accentEnergy)
        }
        .swipeActions(edge: .trailing) {
            if f.source != "bundled" {
                Button("Delete", role: .destructive) { context.delete(f); try? context.save() }
                Button("Edit") { editorFood = f }.tint(AppColor.accentSecondary)
            }
        }
    }

    private func title(_ f: FoodItem) -> String { f.brand.isEmpty ? f.name : "\(f.brand), \(f.name)" }

    /// The serving you used last time, or the food's base amount.
    private func serving(_ f: FoodItem) -> String { "\(formatNumber(f.defaultQuantity)) \(f.defaultUnit.symbol)" }

    private func sourceLabel(_ f: FoodItem) -> String {
        switch f.source {
        case "fdc": return "USDA"
        case "custom": return "Custom"
        default: return "Starter"
        }
    }
}
