import XCTest
@testable import FitnessCore

final class ProgressMathTests: XCTestCase {
    var cal: Calendar = {
        var c = Calendar(identifier: .gregorian)
        c.timeZone = TimeZone(identifier: "UTC")!
        c.firstWeekday = 2
        return c
    }()
    func day(_ d: Int) -> Date { cal.date(from: DateComponents(year: 2026, month: 12, day: d, hour: 12))! }

    func testWeeklyBucketsIncludeEmptyWeeks() {
        // 2026-12-21 is a Monday. Now = Wed 23rd.
        let sessions = [DatedValue(date: day(22), value: 1000), DatedValue(date: day(23), value: 500),
                        DatedValue(date: day(10), value: 800)]
        let b = ProgressMath.weeklyBuckets(sessions, weeks: 4, now: day(23), calendar: cal)
        XCTAssertEqual(b.count, 4)
        XCTAssertEqual(b.map(\.workouts), [0, 1, 0, 2])
        XCTAssertEqual(b.last?.volume, 1500)
        XCTAssertEqual(b[1].volume, 800)
    }

    func testStreakCountsYesterdayButStopsAtGap() {
        let trained = ProgressMath.trainedDays([day(23), day(22), day(21), day(19)], calendar: cal)
        XCTAssertEqual(ProgressMath.currentStreak(trained: trained, now: day(23), calendar: cal), 3)
        XCTAssertEqual(ProgressMath.currentStreak(trained: trained, now: day(24), calendar: cal), 3)
        XCTAssertEqual(ProgressMath.currentStreak(trained: trained, now: day(26), calendar: cal), 0)
    }

    func testOneRepMaxSeriesSkipsWarmupsAndEmptySessions() {
        func set(_ t: SetType, _ w: Double, _ r: Int) -> SetPerformance {
            SetPerformance(type: t, weight: w, reps: r, isCompleted: true)
        }
        let sessions = [
            SessionPerformance(date: day(20), sets: [set(.warmup, 200, 1), set(.normal, 100, 1)]),
            SessionPerformance(date: day(10), sets: [set(.normal, 60, 10)]),
            SessionPerformance(date: day(15), sets: [SetPerformance(type: .normal, weight: 100, reps: 5, isCompleted: false)])
        ]
        let s = ProgressMath.oneRepMaxSeries(sessions)
        XCTAssertEqual(s.map(\.date), [day(10), day(20)])
        XCTAssertEqual(s[0].value, 80, accuracy: 0.001)   // 60 * (1 + 10/30)
        XCTAssertEqual(s[1].value, 100, accuracy: 0.001)
    }

    func testMeasurementChange() {
        XCTAssertNil(ProgressMath.measurementChange([]))
        let one = ProgressMath.measurementChange([DatedValue(date: day(1), value: 90)])
        XCTAssertEqual(one?.latest, 90)
        XCTAssertNil(one?.delta)
        let two = ProgressMath.measurementChange([DatedValue(date: day(9), value: 88), DatedValue(date: day(1), value: 90)])
        XCTAssertEqual(two?.latest, 88)
        XCTAssertEqual(two?.delta, -2)
    }

    func testDailyTotalsFillGaps() {
        let e = [DatedValue(date: day(23), value: 500), DatedValue(date: day(23), value: 300), DatedValue(date: day(21), value: 700)]
        let t = ProgressMath.dailyTotals(e, days: 3, now: day(23), calendar: cal)
        XCTAssertEqual(t.map(\.value), [700, 0, 800])
    }
}
