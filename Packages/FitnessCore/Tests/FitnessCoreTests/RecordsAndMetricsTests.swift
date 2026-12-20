import XCTest
@testable import FitnessCore

final class RecordsAndMetricsTests: XCTestCase {
    func set(_ w: Double, _ r: Int, _ t: SetType = .normal) -> SetPerformance {
        SetPerformance(type: t, weight: w, reps: r, isCompleted: true)
    }

    func testRecordsIgnoreWarmups() throws {
        let s = SessionPerformance(date: Date(), sets: [set(100, 5), set(80, 12), set(200, 5, .warmup)])
        let r = RecordsCalculator.records(from: [s])
        XCTAssertEqual(r.heaviestWeight, 100)
        XCTAssertEqual(r.bestSetVolume, 960)
        XCTAssertEqual(try XCTUnwrap(r.bestEstimatedOneRepMax), 116.67, accuracy: 0.01)
    }

    func testNewRecordDetection() {
        let prior = SessionPerformance(date: Date(), sets: [set(100, 5)])
        XCTAssertTrue(RecordsCalculator.isNewRecord(weight: 102.5, reps: 3, against: [prior]))
        XCTAssertFalse(RecordsCalculator.isNewRecord(weight: 90, reps: 5, against: [prior]))
        XCTAssertTrue(RecordsCalculator.isNewRecord(weight: 10, reps: 5, against: []))
    }

    func testSevenDayAverage() throws {
        let now = Date(timeIntervalSince1970: 10_000_000)
        let day: TimeInterval = 86_400
        let e = [WeightPoint(date: now, kg: 80), WeightPoint(date: now.addingTimeInterval(-2 * day), kg: 82),
                 WeightPoint(date: now.addingTimeInterval(-10 * day), kg: 100)]
        XCTAssertEqual(try XCTUnwrap(BodyMetrics.sevenDayAverage(e, now: now)), 81, accuracy: 0.001)
        XCTAssertNil(BodyMetrics.sevenDayAverage([], now: now))
    }

    func testLimits() {
        XCTAssertTrue(InputLimits.isValid(weight: 500))
        XCTAssertFalse(InputLimits.isValid(weight: 500.5))
        XCTAssertTrue(InputLimits.isValid(reps: 100))
        XCTAssertFalse(InputLimits.isValid(reps: 101))
    }
}
