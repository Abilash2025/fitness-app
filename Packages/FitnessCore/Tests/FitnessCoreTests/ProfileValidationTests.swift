import XCTest
@testable import FitnessCore

final class ProfileValidationTests: XCTestCase {
    func testNumberParsing() {
        XCTAssertEqual(ProfileValidation.number("72,5"), 72.5)
        XCTAssertEqual(ProfileValidation.number(" 80 "), 80)
        XCTAssertNil(ProfileValidation.number(""))
        XCTAssertNil(ProfileValidation.number("abc"))
    }
    func testValidInput() {
        XCTAssertTrue(ProfileValidation.validate(name: "Abilash", age: "27", heightCm: "178", weightKg: "75").isEmpty)
        XCTAssertTrue(ProfileValidation.validate(name: "A", age: "27", heightCm: "178", weightKg: nil).isEmpty)
    }
    func testEachFieldReported() {
        XCTAssertEqual(ProfileValidation.validate(name: "  ", age: "5", heightCm: "50", weightKg: "600").count, 4)
        XCTAssertEqual(ProfileValidation.validate(name: "A", age: "27.5", heightCm: "178", weightKg: "75").count, 1)
    }
}
