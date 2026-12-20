import SwiftUI
import SwiftData
import FitnessCore

enum FDCClient {
    enum Failure: LocalizedError {
        case badQuery, rateLimited, badKey, server(Int), offline
        var errorDescription: String? {
            switch self {
            case .badQuery: return "Type something to search for."
            case .rateLimited: return "USDA's free limit was reached. Try later, or add your own free key in Profile > Settings."
            case .badKey: return "USDA rejected the API key. Check it in Profile > Settings."
            case .server(let c): return "USDA returned an error (\(c))."
            case .offline: return "Couldn't reach USDA. Check your internet connection."
            }
        }
    }

    static func search(_ query: String, apiKey: String) async throws -> [FDCFood] {
        guard let url = FoodDataCentral.searchURL(query: query, apiKey: apiKey) else { throw Failure.badQuery }
        let data: Data, response: URLResponse
        do { (data, response) = try await URLSession.shared.data(from: url) } catch { throw Failure.offline }
        if let http = response as? HTTPURLResponse, http.statusCode != 200 {
            switch http.statusCode {
            case 429: throw Failure.rateLimited
            case 400, 401, 403: throw Failure.badKey
            default: throw Failure.server(http.statusCode)
            }
        }
        return try FoodDataCentral.parseSearch(data)
    }
}

struct FDCSearchView: View {
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @AppStorage("fdcApiKey") private var apiKey = ""
    let meal: MealType
    let day: Date
    let initialQuery: String
    let onLogged: () -> Void

    @State private var query = ""
    @State private var results: [FDCFood] = []
    @State private var loading = false
    @State private var message: String?
    @State private var selected: FoodItem?

    var body: some View {
        NavigationStack {
            List {
                Section {
                    HStack {
                        TextField("e.g. chicken breast", text: $query).submitLabel(.search).onSubmit { Task { await run() } }
                        Button("Search") { Task { await run() } }.disabled(loading)
                    }
                } footer: {
                    Text("Sends your search words to USDA FoodData Central. Nothing else leaves your phone.")
                }
                .listRowBackground(AppColor.surface)

                if loading { Section { ProgressView() }.listRowBackground(Color.clear) }
                if let message { Section { Text(message).foregroundStyle(AppColor.textSecondary) }.listRowBackground(AppColor.surface) }
                Section {
                    ForEach(results, id: \.fdcId) { f in
                        Button {
                            selected = NutritionService.addFDC(f, context: context)
                        } label: {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(f.name).foregroundStyle(AppColor.textPrimary).lineLimit(2)
                                Text("\(f.brand.isEmpty ? "" : f.brand + " · ")\(Int(f.per100g.kcal)) kcal · P \(Int(f.per100g.protein.rounded())) C \(Int(f.per100g.carbs.rounded())) F \(Int(f.per100g.fat.rounded())) per 100 g")
                                    .font(AppFont.caption).foregroundStyle(AppColor.textSecondary)
                            }
                        }
                    }
                }
                .listRowBackground(AppColor.surface)
            }
            .scrollContentBackground(.hidden)
            .appBackground()
            .navigationTitle("USDA search")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Close") { dismiss() } } }
            .sheet(item: $selected) { LogFoodSheet(food: $0, meal: meal, day: day, onLogged: { dismiss(); onLogged() }) }
            .onAppear { if query.isEmpty { query = initialQuery } }
        }
    }

    @MainActor private func run() async {
        loading = true; message = nil
        defer { loading = false }
        do {
            results = try await FDCClient.search(query, apiKey: apiKey)
            if results.isEmpty { message = "No results." }
        } catch {
            results = []
            message = (error as? LocalizedError)?.errorDescription ?? "Search failed."
        }
    }
}
