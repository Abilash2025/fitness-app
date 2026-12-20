import SwiftUI
import SwiftData
import FitnessCore

enum FDCClient {
    enum Failure: LocalizedError {
        case badQuery, rateLimited, badKey(String?), server(Int, String?), offline, unreadable
        var errorDescription: String? {
            switch self {
            case .badQuery: return "Type something to search for."
            case .rateLimited: return "USDA's request limit was reached. Try again in a while, or add your own free key in Profile > Settings."
            case .badKey(let m): return "USDA says the API key is not valid\(m.map { ": \($0)" } ?? ""). Check it in Profile > Settings."
            case .server(let c, let m):
                if c == 400, m == "Invalid request. Please try again." {
                    return "USDA's food service is answering every search with a generic error (400) right now. Your key is fine and the search request follows USDA's documentation, so this looks like a problem on USDA's side. Try again later. The starter list and your own foods still work."
                }
                return "USDA returned error \(c)\(m.map { ": \($0)" } ?? ""). This is not about your key. Try again later."
            case .offline: return "Couldn't reach USDA. Check your internet connection."
            case .unreadable: return "USDA sent a reply this app couldn't read."
            }
        }
    }

    /// Tries the documented GET form first. If USDA answers with anything other than success or a
    /// key/limit problem, tries the documented POST form and reports both answers if both fail.
    static func search(_ query: String, apiKey: String) async throws -> [FDCFood] {
        guard let url = FoodDataCentral.searchURL(query: query, apiKey: apiKey) else { throw Failure.badQuery }
        var get = URLRequest(url: url)
        get.setValue("application/json", forHTTPHeaderField: "Accept")
        get.timeoutInterval = 20
        do { return try await perform(get) }
        catch let Failure.server(code, message) where code == 400 || code == 404 || code == 405 {
            guard let postURL = FoodDataCentral.postURL(apiKey: apiKey), let body = FoodDataCentral.postBody(query: query) else {
                throw Failure.server(code, message)
            }
            var post = URLRequest(url: postURL)
            post.httpMethod = "POST"
            post.httpBody = body
            post.setValue("application/json", forHTTPHeaderField: "Content-Type")
            post.setValue("application/json", forHTTPHeaderField: "Accept")
            post.timeoutInterval = 20
            do { return try await perform(post) }
            catch let Failure.server(code2, message2) { throw Failure.server(code2, message2 ?? message) }
        }
    }

    private static func perform(_ request: URLRequest) async throws -> [FDCFood] {
        let data: Data, response: URLResponse
        do { (data, response) = try await URLSession.shared.data(for: request) } catch { throw Failure.offline }
        if let http = response as? HTTPURLResponse, http.statusCode != 200 {
            let info = FoodDataCentral.errorInfo(data)
            if http.statusCode == 429 { throw Failure.rateLimited }
            if info.isKeyProblem { throw Failure.badKey(info.message) }
            throw Failure.server(http.statusCode, info.message)
        }
        do { return Array(try FoodDataCentral.parseSearch(data).prefix(40)) } catch { throw Failure.unreadable }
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
