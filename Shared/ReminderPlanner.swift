import Foundation

/// Akıllı hatırlatma planı. iOS bildirim anında kod çalıştırmadığı için plan önceden
/// yapılır ve her su kaydında baştan hesaplanır.
enum ReminderPlanner {
    struct Reminder: Equatable {
        var date: Date
        var isToday: Bool
    }

    static let maxPending = 60 // iOS en fazla 64 bekleyen bildirime izin verir.
    static let futureDays = 5

    /// Hedefin gerisindeyken 45, yolundayken 75, öndeyken 120 dakika.
    static func interval(expected: Double, drunk: Double, goal: Double) -> TimeInterval {
        let deficit = (expected - drunk) / goal
        if deficit > 0.15 { return 45 * 60 }
        if deficit > -0.05 { return 75 * 60 }
        return 120 * 60
    }

    static func plan(now: Date, lastDrink: Date?, drunk: Int, goal: Int, clock: DayClock) -> [Reminder] {
        var result: [Reminder] = []
        let today = clock.window(for: now)

        if drunk < goal {
            var t = max(lastDrink ?? today.wake, today.wake)
            let length = today.sleep.timeIntervalSince(today.wake)
            while true {
                let expected = Double(goal) * t.timeIntervalSince(today.wake) / length
                t += interval(expected: expected, drunk: Double(drunk), goal: Double(goal))
                // Uykudan önceki son yarım saatte rahatsız etme.
                guard t <= today.sleep.addingTimeInterval(-30 * 60) else { break }
                if t > now.addingTimeInterval(60) { result.append(Reminder(date: t, isToday: true)) }
            }
        }

        // Uygulama açılmazsa da sonraki günlerde seyrek hatırlatma sürsün.
        let start = clock.dayStart(for: now)
        for offset in 1...futureDays {
            let day = clock.window(dayStart: clock.calendar.date(byAdding: .day, value: offset, to: start)!)
            var t = day.wake.addingTimeInterval(30 * 60)
            while t <= day.sleep.addingTimeInterval(-30 * 60) {
                result.append(Reminder(date: t, isToday: false))
                t += 120 * 60
            }
        }
        return Array(result.prefix(maxPending))
    }
}

extension WaterData {
    func reminderPlan(now: Date) -> [ReminderPlanner.Reminder] {
        ReminderPlanner.plan(now: now, lastDrink: entries(on: now).map(\.date).max(),
                             drunk: total(on: now), goal: goal(on: now), clock: profile.clock)
    }
}
