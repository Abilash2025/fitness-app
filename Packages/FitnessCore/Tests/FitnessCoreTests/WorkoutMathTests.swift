import XCTest
@testable import FitnessCore

final class WorkoutMathTests: XCTestCase {
    func testVolumeIgnoresWarmupsAndUnlogged() {
        let sets = [
            SetPerformance(type: .warmup, weight: 20, reps: 10, isCompleted: true),
            SetPerformance(type: .normal, weight: 50, reps: 10, isCompleted: true),
            SetPerformance(type: .drop, weight: 40, reps: 8, isCompleted: true),
            SetPerformance(type: .normal, weight: 50, reps: 10, isCompleted: false),
        ]
        XCTAssertEqual(WorkoutMath.volume(sets), 820)
        XCTAssertEqual(WorkoutMath.loggedSetCount(sets), 3)
    }

    func testRestTimer() {
        let t0 = Date(timeIntervalSince1970: 1000)
        var t = RestTimer(startingAt: t0, seconds: 90)
        XCTAssertEqual(t.remaining(at: t0.addingTimeInterval(30)), 60)
        XCTAssertFalse(t.isFinished(at: t0.addingTimeInterval(89)))
        XCTAssertTrue(t.isFinished(at: t0.addingTimeInterval(90)))
        t.adjust(by: 15, at: t0.addingTimeInterval(30))
        XCTAssertEqual(t.remaining(at: t0.addingTimeInterval(30)), 75)
        t.adjust(by: -500, at: t0.addingTimeInterval(30))
        XCTAssertEqual(t.remaining(at: t0.addingTimeInterval(30)), 0)
        XCTAssertEqual(RestTimer.format(75), "1:15")
        XCTAssertEqual(RestTimer.format(59.2), "1:00")
    }
}
