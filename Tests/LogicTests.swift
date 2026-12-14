import XCTest

final class LogicTests: XCTestCase {
    let cal: Calendar = { var c = Calendar(identifier: .gregorian); c.timeZone = .current; return c }()
    func at(_ d: Int, _ h: Int, _ m: Int = 0) -> Date {
        cal.date(from: DateComponents(year: 2026, month: 12, day: d, hour: h, minute: m))!
    }

    func testGoal() {
        XCTAssertEqual(Goal.daily(weightKg: 60, exerciseMinutes: 0), 2000)
        XCTAssertEqual(Goal.daily(weightKg: 60, exerciseMinutes: 30), 2350)
        XCTAssertEqual(Goal.daily(weightKg: 30, exerciseMinutes: 0), 1500)
        XCTAssertEqual(Goal.daily(weightKg: 60, exerciseMinutes: 600), 3000)
    }

    func testDayBoundaryAfterMidnight() {
        let late = DayClock(wakeMinutes: 9 * 60, sleepMinutes: 60)
        XCTAssertEqual(late.key(for: at(15, 0, 30)), "2026-12-14")
        XCTAssertEqual(late.key(for: at(15, 1, 30)), "2026-12-15")
        XCTAssertEqual(late.nextReset(after: at(15, 0, 30)), at(15, 1))
        XCTAssertEqual(DayClock(wakeMinutes: 480, sleepMinutes: 1380).key(for: at(15, 0, 30)), "2026-12-15")
    }

    func testBehindGetsMoreRemindersThanAhead() {
        let clock = DayClock(wakeMinutes: 480, sleepMinutes: 1380)
        func today(_ drunk: Int) -> [ReminderPlanner.Reminder] {
            ReminderPlanner.plan(now: at(14, 14), lastDrink: at(14, 14), drunk: drunk, goal: 2000, clock: clock).filter(\.isToday)
        }
        XCTAssertGreaterThan(today(200).count, today(1600).count)
        XCTAssertEqual(today(200).first?.date, at(14, 14, 45))
        XCTAssertEqual(today(1600).first?.date, at(14, 16))
        XCTAssertTrue(today(2000).isEmpty)
    }

    func testNeverDuringSleepAndUnderLimit() {
        for (wake, sleep) in [(480, 1380), (540, 60), (1080, 600), (420, 0)] {
            let clock = DayClock(wakeMinutes: wake, sleepMinutes: sleep)
            for hour in 0..<24 {
                let now = at(14, hour)
                let plan = ReminderPlanner.plan(now: now, lastDrink: nil, drunk: 0, goal: 2000, clock: clock)
                XCTAssertLessThanOrEqual(plan.count, 60)
                XCTAssertFalse(plan.isEmpty)
                for r in plan {
                    let w = clock.window(for: r.date)
                    XCTAssertTrue(r.date > now && r.date >= w.wake && r.date < w.sleep)
                }
            }
        }
    }

    func testBadgesAndUndo() {
        var d = WaterData()
        d.profile.weightKg = 60
        for day in 12...14 {
            d.entries.append(DrinkEntry(date: at(day, 12), ml: 2000))
            _ = d.refreshAchievements(now: at(day, 12))
        }
        XCTAssertEqual(d.streak(endingOn: at(14, 12)), 3)
        XCTAssertNotNil(d.badges["streak3"])
        d.entries.removeLast()
        _ = d.refreshAchievements(now: at(14, 12))
        XCTAssertNil(d.badges["streak3"])
        XCTAssertNotNil(d.badges["firstGoal"])
    }
}
