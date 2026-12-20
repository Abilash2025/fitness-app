import XCTest
@testable import FitnessCore

final class WorkoutTimerTests: XCTestCase {
    let t0 = Date(timeIntervalSince1970: 1_000_000)

    func testElapsedFromTimestampsOnly() {
        let timer = WorkoutTimer(startedAt: t0)
        XCTAssertEqual(timer.elapsed(at: t0.addingTimeInterval(90)), 90)
        XCTAssertEqual(timer.elapsed(at: t0.addingTimeInterval(-5)), 0)
    }

    func testPauseResumeAndFinish() {
        var timer = WorkoutTimer(startedAt: t0)
        timer.pause(at: t0.addingTimeInterval(60))
        XCTAssertEqual(timer.elapsed(at: t0.addingTimeInterval(500)), 60)
        timer.resume(at: t0.addingTimeInterval(160))
        XCTAssertEqual(timer.elapsed(at: t0.addingTimeInterval(200)), 100)
        timer.finish(at: t0.addingTimeInterval(260))
        XCTAssertTrue(timer.isFinished)
        XCTAssertEqual(timer.elapsed(at: t0.addingTimeInterval(9999)), 160)
    }

    func testFinishWhilePausedStopsAtPause() {
        var timer = WorkoutTimer(startedAt: t0)
        timer.pause(at: t0.addingTimeInterval(100))
        timer.finish(at: t0.addingTimeInterval(400))
        XCTAssertEqual(timer.elapsed(at: t0.addingTimeInterval(1000)), 100)
    }

    func testSurvivesEncodeDecode() throws {
        var timer = WorkoutTimer(startedAt: t0)
        timer.pause(at: t0.addingTimeInterval(30))
        let data = try JSONEncoder().encode(timer)
        let back = try JSONDecoder().decode(WorkoutTimer.self, from: data)
        XCTAssertEqual(back, timer)
        XCTAssertEqual(back.elapsed(at: t0.addingTimeInterval(9000)), 30)
    }

    func testFormat() {
        XCTAssertEqual(WorkoutTimer.format(3725), "01:02:05")
        XCTAssertEqual(WorkoutTimer.format(0), "00:00:00")
    }
}

final class WarmupTests: XCTestCase {
    func testFortyKg() {
        let w = WarmupCalculator.warmups(workingWeight: 40)
        XCTAssertEqual(w, [WarmupSet(weight: 15, reps: 10), WarmupSet(weight: 25, reps: 5), WarmupSet(weight: 32.5, reps: 3)])
    }

    func testMinimumBarWeightDeduplicates() {
        let w = WarmupCalculator.warmups(workingWeight: 40, minimumWeight: 20)
        XCTAssertEqual(w.map(\.weight), [20, 25, 32.5])
        let light = WarmupCalculator.warmups(workingWeight: 25, minimumWeight: 20)
        XCTAssertEqual(light.map(\.weight), [20])
    }

    func testNoWarmupsForTinyOrInvalid() {
        XCTAssertTrue(WarmupCalculator.warmups(workingWeight: 0).isEmpty)
        XCTAssertTrue(WarmupCalculator.warmups(workingWeight: 20, minimumWeight: 20).isEmpty)
    }
}

final class PreviousPerformanceTests: XCTestCase {
    func d(_ n: Int) -> Date { Date(timeIntervalSince1970: Double(n) * 86_400) }
    func s(_ t: SetType, _ w: Double, _ r: Int, done: Bool = true) -> SetPerformance {
        SetPerformance(type: t, weight: w, reps: r, isCompleted: done)
    }

    func testMatchesWarmupsAndWorkingSetsSeparately() {
        let hist = [SessionPerformance(date: d(1), sets: [s(.warmup, 10, 12), s(.normal, 20, 10), s(.normal, 20, 8)])]
        let prev = PreviousPerformanceResolver.previousSets(for: [.warmup, .normal, .normal, .normal], history: hist)
        XCTAssertEqual(prev[0], PreviousSet(weight: 10, reps: 12))
        XCTAssertEqual(prev[1], PreviousSet(weight: 20, reps: 10))
        XCTAssertEqual(prev[2], PreviousSet(weight: 20, reps: 8))
        XCTAssertEqual(prev[3], PreviousSet(weight: 20, reps: 8)) // falls back to last
        XCTAssertEqual(prev[1]?.text, "20 × 10")
    }

    func testUsesMostRecentSessionAndSkipsUnloggedOnes() {
        let hist = [
            SessionPerformance(date: d(1), sets: [s(.normal, 30, 10)]),
            SessionPerformance(date: d(3), sets: [s(.normal, 99, 1, done: false)]), // incomplete
            SessionPerformance(date: d(2), sets: [s(.normal, 35, 9)])
        ]
        XCTAssertEqual(PreviousPerformanceResolver.previousSets(for: [.normal], history: hist), [PreviousSet(weight: 35, reps: 9)])
    }

    func testNoHistoryOrNoWarmups() {
        XCTAssertEqual(PreviousPerformanceResolver.previousSets(for: [.normal], history: []), [nil])
        let hist = [SessionPerformance(date: d(1), sets: [s(.normal, 20, 10)])]
        XCTAssertEqual(PreviousPerformanceResolver.previousSets(for: [.warmup], history: hist), [nil])
    }
}

final class ProgressionTests: XCTestCase {
    func d(_ n: Int) -> Date { Date(timeIntervalSince1970: Double(n) * 86_400) }
    func set(_ w: Double, _ r: Int, tw: Double? = nil, tr: Int? = nil, done: Bool = true, type: SetType = .normal) -> SetPerformance {
        SetPerformance(type: type, targetWeight: tw, targetReps: tr, weight: w, reps: r, isCompleted: done)
    }
    func session(_ n: Int, _ sets: [SetPerformance]) -> SessionPerformance { SessionPerformance(date: d(n), sets: sets) }

    func testNoHistoryGivesNoRecommendation() {
        XCTAssertNil(ProgressionEngine.recommend(history: []))
        XCTAssertNil(ProgressionEngine.recommend(history: [session(1, [set(20, 10, done: false)])]))
        XCTAssertNil(ProgressionEngine.recommend(history: [session(1, [set(10, 12, type: .warmup)])]))
    }

    func testTopOfRangeAddsWeightAndResetsReps() {
        let r = ProgressionEngine.recommend(history: [session(1, [set(40, 12, tw: 40, tr: 12), set(40, 12, tw: 40, tr: 12), set(40, 13)])])
        XCTAssertEqual(r?.kind, .increaseWeight)
        XCTAssertEqual(r?.weight, 42.5)
        XCTAssertEqual(r?.reps, 8)
    }

    func testHitTargetBelowTopAddsOneRep() {
        let r = ProgressionEngine.recommend(history: [session(1, [set(40, 10, tw: 40, tr: 10), set(40, 9, tw: 40, tr: 9)])])
        XCTAssertEqual(r?.kind, .addRep)
        XCTAssertEqual(r?.weight, 40)
        XCTAssertEqual(r?.reps, 10)
    }

    func testNoTargetsFallsBackToRepRange() {
        let r = ProgressionEngine.recommend(history: [session(1, [set(40, 9), set(40, 10)])])
        XCTAssertEqual(r?.kind, .addRep)
        XCTAssertEqual(r?.reps, 10)
    }

    func testMissedOnceRepeatsTarget() {
        let r = ProgressionEngine.recommend(history: [session(1, [set(40, 10, tw: 40, tr: 10), set(40, 8, tw: 40, tr: 10)])])
        XCTAssertEqual(r?.kind, .repeatTarget)
        XCTAssertEqual(r?.weight, 40)
        XCTAssertEqual(r?.reps, 10)
    }

    func testMissedTwiceReducesWeight() {
        let missed1 = session(1, [set(40, 7, tw: 40, tr: 10)])
        let missed2 = session(2, [set(40, 7, tw: 40, tr: 10)])
        let r = ProgressionEngine.recommend(history: [missed1, missed2])
        XCTAssertEqual(r?.kind, .reduceWeight)
        XCTAssertEqual(r?.weight, 35) // 36 floored to 2.5 step
        XCTAssertEqual(r?.reps, 8)
    }

    func testDropSetsAndIncompleteSetsAreIgnored() {
        let r = ProgressionEngine.recommend(history: [session(1, [set(40, 10, tw: 40, tr: 10), set(20, 15, type: .drop), set(40, 2, done: false)])])
        XCTAssertEqual(r?.weight, 40)
        XCTAssertEqual(r?.reps, 11)
    }

    func testUsesLatestSessionOnly() {
        let old = session(1, [set(30, 12)])
        let new = session(5, [set(40, 9, tw: 40, tr: 9)])
        XCTAssertEqual(ProgressionEngine.recommend(history: [old, new])?.weight, 40)
    }

    func testReasonIsExplainable() {
        let r = ProgressionEngine.recommend(history: [session(1, [set(40, 12)])])
        XCTAssertFalse(r?.reason.isEmpty ?? true)
        XCTAssertEqual(r?.text, "42.5 × 8")
    }
}
