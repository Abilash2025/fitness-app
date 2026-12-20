import XCTest
@testable import FitnessCore

final class NutritionTests: XCTestCase {
    let chicken = FoodBasis(baseQuantity: 100, baseUnit: .gram,
                            nutrition: Nutrition(kcal: 165, protein: 31, carbs: 0, fat: 3.6),
                            gramsPerPiece: 120, gramsPerServing: 150)

    func testScalesToTwoHundredGrams() throws {
        let n = try NutritionCalculator.nutrition(for: chicken, quantity: 200, unit: .gram)
        XCTAssertEqual(n.kcal, 330, accuracy: 0.001)
        XCTAssertEqual(n.protein, 62, accuracy: 0.001)
        XCTAssertEqual(n.carbs, 0, accuracy: 0.001)
        XCTAssertEqual(n.fat, 7.2, accuracy: 0.001)
    }

    func testKilogramsAndPiecesAndServings() throws {
        XCTAssertEqual(try NutritionCalculator.nutrition(for: chicken, quantity: 0.5, unit: .kilogram).kcal, 825, accuracy: 0.001)
        XCTAssertEqual(try NutritionCalculator.nutrition(for: chicken, quantity: 2, unit: .piece).kcal, 396, accuracy: 0.001)
        XCTAssertEqual(try NutritionCalculator.nutrition(for: chicken, quantity: 1, unit: .serving).kcal, 247.5, accuracy: 0.001)
    }

    func testVolumeFood() throws {
        let milk = FoodBasis(baseQuantity: 100, baseUnit: .millilitre, nutrition: Nutrition(kcal: 60, protein: 3.2, carbs: 4.8, fat: 3.3))
        XCTAssertEqual(try NutritionCalculator.nutrition(for: milk, quantity: 1, unit: .cup).kcal, 144, accuracy: 0.001)
        XCTAssertEqual(try NutritionCalculator.nutrition(for: milk, quantity: 0.25, unit: .litre).kcal, 150, accuracy: 0.001)
    }

    func testIncompatibleAndInvalid() {
        let milk = FoodBasis(baseQuantity: 100, baseUnit: .millilitre, nutrition: Nutrition(kcal: 60))
        XCTAssertThrowsError(try NutritionCalculator.nutrition(for: milk, quantity: 100, unit: .gram)) {
            XCTAssertEqual($0 as? NutritionError, .incompatibleUnits)
        }
        XCTAssertThrowsError(try NutritionCalculator.nutrition(for: chicken, quantity: -1, unit: .gram)) {
            XCTAssertEqual($0 as? NutritionError, .invalidQuantity)
        }
        let bad = FoodBasis(baseQuantity: 0, baseUnit: .gram, nutrition: .zero)
        XCTAssertThrowsError(try NutritionCalculator.nutrition(for: bad, quantity: 10, unit: .gram))
    }

    func testPerPieceFood() throws {
        let egg = FoodBasis(baseQuantity: 1, baseUnit: .piece, nutrition: Nutrition(kcal: 72, protein: 6.3, carbs: 0.4, fat: 4.8), gramsPerPiece: 50)
        XCTAssertEqual(try NutritionCalculator.nutrition(for: egg, quantity: 3, unit: .piece).kcal, 216, accuracy: 0.001)
        XCTAssertEqual(try NutritionCalculator.nutrition(for: egg, quantity: 100, unit: .gram).kcal, 144, accuracy: 0.001)
    }

    func testTotalsAndProgress() {
        let total = NutritionCalculator.total([Nutrition(kcal: 100, protein: 10), Nutrition(kcal: 50, protein: 5, carbs: 2, fat: 1)])
        XCTAssertEqual(total, Nutrition(kcal: 150, protein: 15, carbs: 2, fat: 1))
        XCTAssertEqual(NutritionCalculator.total([]), .zero)
        XCTAssertEqual(NutritionCalculator.progress(consumed: 50, target: 200), 0.25, accuracy: 0.0001)
        XCTAssertEqual(NutritionCalculator.progress(consumed: 500, target: 200), 1)
        XCTAssertEqual(NutritionCalculator.progress(consumed: 50, target: 0), 0)
    }

    func testUnitConverter() {
        XCTAssertEqual(UnitConverter.convert(1500, from: .gram, to: .kilogram), 1.5)
        XCTAssertEqual(UnitConverter.convert(2, from: .litre, to: .millilitre), 2000)
        XCTAssertEqual(UnitConverter.convert(1, from: .cup, to: .millilitre), 240)
        XCTAssertNil(UnitConverter.convert(1, from: .gram, to: .millilitre))
        XCTAssertNil(UnitConverter.convert(1, from: .piece, to: .serving))
        XCTAssertEqual(UnitConverter.convert(3, from: .piece, to: .piece), 3)
    }
}
