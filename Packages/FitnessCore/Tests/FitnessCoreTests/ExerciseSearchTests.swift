import XCTest
@testable import FitnessCore

final class ExerciseSearchTests: XCTestCase {
    func m(_ q: String = "", muscle: MuscleGroup? = nil, eq: String? = nil, secondary: Bool = false) -> Bool {
        ExerciseSearch.matches(name: "Incline Dumbbell Press", primary: [.chest], secondary: [.triceps, .frontDelts],
                               equipment: "Dumbbell", query: q, muscle: muscle, equipmentFilter: eq, includeSecondary: secondary)
    }
    func testQuery() {
        XCTAssertTrue(m())
        XCTAssertTrue(m("incline press"))
        XCTAssertTrue(m("DUMBBELL"))
        XCTAssertTrue(m("front delts"))
        XCTAssertFalse(m("squat"))
    }
    func testFilters() {
        XCTAssertTrue(m(muscle: .chest))
        XCTAssertFalse(m(muscle: .triceps))
        XCTAssertTrue(m(muscle: .triceps, secondary: true))
        XCTAssertTrue(m(eq: "dumbbell"))
        XCTAssertFalse(m(eq: "Barbell"))
    }
    func testVideoURL() {
        XCTAssertEqual(ExerciseSearch.videoURL("youtube.com/watch?v=abc")?.absoluteString, "https://youtube.com/watch?v=abc")
        XCTAssertNotNil(ExerciseSearch.videoURL("http://example.com/x"))
        XCTAssertNil(ExerciseSearch.videoURL("javascript://x.y/%0aalert(1)"))
        XCTAssertNil(ExerciseSearch.videoURL("not a url"))
        XCTAssertNil(ExerciseSearch.videoURL(""))
        XCTAssertNil(ExerciseSearch.videoURL("localhost"))
    }
    func testNameProblem() {
        XCTAssertNotNil(ExerciseSearch.nameProblem("  ", existing: []))
        XCTAssertNotNil(ExerciseSearch.nameProblem("squat", existing: ["Squat"]))
        XCTAssertNil(ExerciseSearch.nameProblem("Squat", existing: ["Squat"], editing: "Squat"))
        XCTAssertNil(ExerciseSearch.nameProblem("Cable Row", existing: ["Squat"]))
    }
}
