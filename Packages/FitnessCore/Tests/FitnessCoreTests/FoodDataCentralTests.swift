import XCTest
@testable import FitnessCore

final class FoodDataCentralTests: XCTestCase {
    let sample = """
    {"foods":[
      {"fdcId":171077,"description":"Chicken, broilers or fryers, breast, cooked","foodNutrients":[
        {"nutrientId":1003,"nutrientName":"Protein","unitName":"G","value":31.0},
        {"nutrientId":1004,"nutrientName":"Total lipid (fat)","unitName":"G","value":3.6},
        {"nutrientId":1005,"nutrientName":"Carbohydrate, by difference","unitName":"G","value":0},
        {"nutrientId":1008,"nutrientName":"Energy","unitName":"KCAL","value":165}]},
      {"fdcId":2,"description":"GREEK YOGURT","brandOwner":"ACME FOODS","foodNutrients":[
        {"nutrientId":1003,"value":10},{"nutrientId":1004,"value":0},{"nutrientId":1005,"value":4},
        {"nutrientId":1062,"unitName":"KJ","value":251.04}]},
      {"fdcId":3,"description":"No energy listed","foodNutrients":[
        {"nutrientId":1003,"value":10},{"nutrientId":1004,"value":5},{"nutrientId":1005,"value":20}]},
      {"fdcId":4,"description":"Empty","foodNutrients":[]},
      {"fdcId":5,"foodNutrients":[]}
    ]}
    """.data(using: .utf8)!

    func testParsesEnergyVariants() throws {
        let foods = try FoodDataCentral.parseSearch(sample)
        XCTAssertEqual(foods.map(\.fdcId), [171077, 2, 3])
        XCTAssertEqual(foods[0].per100g, Nutrition(kcal: 165, protein: 31, carbs: 0, fat: 3.6))
        XCTAssertEqual(foods[1].per100g.kcal, 60, "kJ converted to kcal")
        XCTAssertEqual(foods[1].name, "Greek Yogurt")
        XCTAssertEqual(foods[1].brand, "Acme Foods")
        let estimated: Double = 165   // 10 g protein x 4 + 20 g carbs x 4 + 5 g fat x 9
        XCTAssertEqual(foods[2].per100g.kcal, estimated, "estimated from macros when no energy value")
    }

    func testEmptyAndBadJSON() throws {
        XCTAssertEqual(try FoodDataCentral.parseSearch(Data("{}".utf8)), [])
        XCTAssertThrowsError(try FoodDataCentral.parseSearch(Data("nope".utf8)))
    }

    func testSearchURL() throws {
        let url = try XCTUnwrap(FoodDataCentral.searchURL(query: "greek yogurt & oats", apiKey: " abc "))
        let c = URLComponents(url: url, resolvingAgainstBaseURL: false)
        XCTAssertEqual(c?.host, "api.nal.usda.gov")
        XCTAssertEqual(c?.queryItems?.first { $0.name == "query" }?.value, "greek yogurt & oats")
        XCTAssertEqual(c?.queryItems?.first { $0.name == "api_key" }?.value, "abc")
        XCTAssertEqual(try XCTUnwrap(URLComponents(url: XCTUnwrap(FoodDataCentral.searchURL(query: "x", apiKey: "")), resolvingAgainstBaseURL: false)?
            .queryItems?.first { $0.name == "api_key" }?.value), "DEMO_KEY")
        XCTAssertNil(FoodDataCentral.searchURL(query: "  ", apiKey: "k"))
    }

    func testAvailableUnits() {
        let rice = FoodBasis(baseQuantity: 100, baseUnit: .gram, nutrition: Nutrition(kcal: 130))
        XCTAssertEqual(NutritionCalculator.availableUnits(for: rice), [.gram, .kilogram])
        let egg = FoodBasis(baseQuantity: 100, baseUnit: .gram, nutrition: Nutrition(kcal: 143), gramsPerPiece: 50, gramsPerServing: 100)
        XCTAssertEqual(NutritionCalculator.availableUnits(for: egg), [.gram, .kilogram, .piece, .serving])
        let milk = FoodBasis(baseQuantity: 100, baseUnit: .millilitre, nutrition: Nutrition(kcal: 61))
        XCTAssertEqual(NutritionCalculator.availableUnits(for: milk), [.millilitre, .litre, .cup])
    }
}
