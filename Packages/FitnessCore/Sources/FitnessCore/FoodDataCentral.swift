import Foundation

/// A food from USDA FoodData Central search, with nutrition per 100 g.
public struct FDCFood: Equatable, Sendable {
    public var fdcId: Int
    public var name: String
    public var brand: String
    public var per100g: Nutrition

    public init(fdcId: Int, name: String, brand: String, per100g: Nutrition) {
        self.fdcId = fdcId; self.name = name; self.brand = brand; self.per100g = per100g
    }
}

/// Request building and response parsing for the free USDA FoodData Central API.
/// No networking here, so it can be tested with sample JSON.
public enum FoodDataCentral {
    public static let demoKey = "DEMO_KEY"

    /// The documented form: `api_key` and `query` only. Results are trimmed by the caller.
    public static func searchURL(query: String, apiKey: String) -> URL? {
        let q = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !q.isEmpty else { return nil }
        var c = URLComponents(string: "https://api.nal.usda.gov/fdc/v1/foods/search")
        c?.queryItems = [
            URLQueryItem(name: "api_key", value: cleanKey(apiKey)),
            URLQueryItem(name: "query", value: q),
        ]
        return c?.url
    }

    /// Fallback form of the same search (USDA documents both): POST with a JSON body.
    public static func postURL(apiKey: String) -> URL? {
        var c = URLComponents(string: "https://api.nal.usda.gov/fdc/v1/foods/search")
        c?.queryItems = [URLQueryItem(name: "api_key", value: cleanKey(apiKey))]
        return c?.url
    }

    public static func postBody(query: String, pageSize: Int = 40) -> Data? {
        let q = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !q.isEmpty else { return nil }
        return try? JSONSerialization.data(withJSONObject: ["query": q, "pageSize": pageSize] as [String: Any])
    }

    /// Removes whitespace, line breaks and surrounding quotes that sneak in when a key is pasted.
    public static func cleanKey(_ raw: String) -> String {
        let t = raw.components(separatedBy: .whitespacesAndNewlines).joined()
            .trimmingCharacters(in: CharacterSet(charactersIn: "\"'`“”‘’"))
        return t.isEmpty ? demoKey : t
    }

    public struct ErrorInfo: Equatable, Sendable {
        public var code: String?
        public var message: String?
        public var isKeyProblem: Bool {
            guard let c = code else { return false }
            return c.hasPrefix("API_KEY")
        }
    }

    /// Reads the error body from either shape USDA uses:
    /// `{"error":{"code":"API_KEY_INVALID","message":"..."}}` or `{"error":"Bad Request","message":"..."}`.
    public static func errorInfo(_ data: Data) -> ErrorInfo {
        guard let obj = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else { return ErrorInfo() }
        if let nested = obj["error"] as? [String: Any] {
            return ErrorInfo(code: nested["code"] as? String, message: nested["message"] as? String)
        }
        return ErrorInfo(code: nil, message: (obj["message"] as? String) ?? (obj["error"] as? String))
    }

    private struct Response: Decodable { var foods: [Item]? }
    private struct Item: Decodable {
        var fdcId: Int
        var description: String?
        var brandName: String?
        var brandOwner: String?
        var foodNutrients: [Nutrient]?
    }
    private struct Nutrient: Decodable {
        var nutrientId: Int?
        var nutrientName: String?
        var unitName: String?
        var value: Double?
    }

    public static func parseSearch(_ data: Data) throws -> [FDCFood] {
        let response = try JSONDecoder().decode(Response.self, from: data)
        return (response.foods ?? []).compactMap { item in
            guard let raw = item.description?.trimmingCharacters(in: .whitespaces), !raw.isEmpty else { return nil }
            let nutrients = item.foodNutrients ?? []
            func value(_ id: Int, name: String) -> Double? {
                nutrients.first { $0.nutrientId == id || $0.nutrientName == name }?.value
            }
            let protein = value(1003, name: "Protein") ?? 0
            let fat = value(1004, name: "Total lipid (fat)") ?? 0
            let carbs = value(1005, name: "Carbohydrate, by difference") ?? 0
            var kcal = nutrients.first { ($0.nutrientId == 1008 || $0.nutrientName == "Energy") && $0.unitName?.uppercased() == "KCAL" }?.value
            if kcal == nil, let kj = nutrients.first(where: { ($0.nutrientId == 1062 || $0.nutrientName == "Energy") && $0.unitName?.uppercased() == "KJ" })?.value {
                kcal = kj / 4.184
            }
            if kcal == nil, protein + fat + carbs > 0 { kcal = protein * 4 + carbs * 4 + fat * 9 }
            guard let energy = kcal else { return nil }
            let name = raw == raw.uppercased() ? raw.capitalized : raw
            let brand = (item.brandName ?? item.brandOwner ?? "")
            return FDCFood(fdcId: item.fdcId, name: name, brand: brand == brand.uppercased() ? brand.capitalized : brand,
                           per100g: Nutrition(kcal: energy.rounded(), protein: protein, carbs: carbs, fat: fat))
        }
    }
}
