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

    public static func searchURL(query: String, apiKey: String, pageSize: Int = 25) -> URL? {
        let q = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !q.isEmpty else { return nil }
        var c = URLComponents(string: "https://api.nal.usda.gov/fdc/v1/foods/search")
        let key = apiKey.trimmingCharacters(in: .whitespacesAndNewlines)
        c?.queryItems = [
            URLQueryItem(name: "query", value: q),
            URLQueryItem(name: "pageSize", value: String(min(max(pageSize, 1), 50))),
            URLQueryItem(name: "dataType", value: "Foundation,SR Legacy,Branded"),
            URLQueryItem(name: "api_key", value: key.isEmpty ? demoKey : key),
        ]
        return c?.url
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
