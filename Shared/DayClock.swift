import Foundation

/// Kullanıcının gününü hesaplar. Gece yarısından sonra uyuyan biri için
/// 00:30'da içilen su hâlâ önceki güne sayılır.
struct DayClock {
    var wakeMinutes: Int
    var sleepMinutes: Int
    var calendar: Calendar = {
        var c = Calendar(identifier: .gregorian)
        c.timeZone = .current
        return c
    }()

    private var crossesMidnight: Bool { sleepMinutes <= wakeMinutes }

    func dayStart(for date: Date) -> Date {
        let midnight = calendar.startOfDay(for: date)
        guard crossesMidnight, date < at(sleepMinutes, on: midnight) else { return midnight }
        return calendar.date(byAdding: .day, value: -1, to: midnight)!
    }

    func key(for date: Date) -> String {
        let c = calendar.dateComponents([.year, .month, .day], from: dayStart(for: date))
        return String(format: "%04d-%02d-%02d", c.year!, c.month!, c.day!)
    }

    func window(for date: Date) -> (wake: Date, sleep: Date) {
        window(dayStart: dayStart(for: date))
    }

    func window(dayStart: Date) -> (wake: Date, sleep: Date) {
        let sleepDay = crossesMidnight ? calendar.date(byAdding: .day, value: 1, to: dayStart)! : dayStart
        return (at(wakeMinutes, on: dayStart), at(sleepMinutes, on: sleepDay))
    }

    /// Sayacın sıfırlandığı an.
    func nextReset(after date: Date) -> Date {
        let next = calendar.date(byAdding: .day, value: 1, to: dayStart(for: date))!
        return crossesMidnight ? at(sleepMinutes, on: next) : next
    }

    private func at(_ minutes: Int, on midnight: Date) -> Date {
        calendar.date(bySettingHour: minutes / 60, minute: minutes % 60, second: 0, of: midnight)
            ?? midnight.addingTimeInterval(Double(minutes) * 60)
    }
}
