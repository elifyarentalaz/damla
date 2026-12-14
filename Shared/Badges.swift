import Foundation

enum Badge: String, CaseIterable, Identifiable {
    case firstDrop, firstGoal, earlyBird, activeDay, streak3, streak7, streak30, total10, total50, total100

    var id: String { rawValue }

    var icon: String {
        switch self {
        case .firstDrop: "drop.fill"
        case .firstGoal: "target"
        case .earlyBird: "sunrise.fill"
        case .activeDay: "figure.run"
        case .streak3: "flame"
        case .streak7: "flame.fill"
        case .streak30: "crown.fill"
        case .total10: "drop.triangle.fill"
        case .total50: "water.waves"
        case .total100: "trophy.fill"
        }
    }

    var title: String {
        switch self {
        case .firstDrop: String(localized: "First drop")
        case .firstGoal: String(localized: "On target")
        case .earlyBird: String(localized: "Early bird")
        case .activeDay: String(localized: "Active day")
        case .streak3: String(localized: "Warming up")
        case .streak7: String(localized: "Full week")
        case .streak30: String(localized: "Monthly legend")
        case .total10: String(localized: "Puddle")
        case .total50: String(localized: "Pool")
        case .total100: String(localized: "Ocean")
        }
    }

    var detail: String {
        switch self {
        case .firstDrop: String(localized: "Log your first water")
        case .firstGoal: String(localized: "Reach your daily goal")
        case .earlyBird: String(localized: "Drink within an hour of waking up")
        case .activeDay: String(localized: "Reach your goal on a day you exercise")
        case .streak3: String(localized: "Reach your goal 3 days in a row")
        case .streak7: String(localized: "Reach your goal 7 days in a row")
        case .streak30: String(localized: "Reach your goal 30 days in a row")
        case .total10: String(localized: "Drink 10 liters in total")
        case .total50: String(localized: "Drink 50 liters in total")
        case .total100: String(localized: "Drink 100 liters in total")
        }
    }

    func isMet(_ d: WaterData, now: Date) -> Bool {
        let clock = d.profile.clock
        let liters = d.entries.reduce(0) { $0 + $1.ml } / 1000
        switch self {
        case .firstDrop: return !d.entries.isEmpty
        case .firstGoal: return !d.goalDays.isEmpty
        case .earlyBird:
            let wake = clock.window(for: now).wake
            return d.entries(on: now).contains { $0.date >= wake && $0.date <= wake.addingTimeInterval(3600) }
        case .activeDay: return d.goalDays.contains(clock.key(for: now)) && d.exerciseMinutes(on: now) > 0
        case .streak3: return d.streak(endingOn: now) >= 3
        case .streak7: return d.streak(endingOn: now) >= 7
        case .streak30: return d.streak(endingOn: now) >= 30
        case .total10: return liters >= 10
        case .total50: return liters >= 50
        case .total100: return liters >= 100
        }
    }
}

extension WaterData {
    func streak(endingOn date: Date) -> Int {
        let clock = profile.clock
        // Uyanma saatinden geriye gidilir; her adım kesin olarak bir önceki güne düşer.
        var day = clock.window(for: date).wake
        var count = 0
        while goalDays.contains(clock.key(for: day)) {
            count += 1
            day = clock.calendar.date(byAdding: .day, value: -1, to: day)!
        }
        return count
    }

    /// Hedef ve rozet durumunu günceller, yeni kazanılan rozetleri döndürür.
    /// Bugün kazanılıp koşulu bozulan rozet (yanlış kayıt geri alındıysa) silinir.
    mutating func refreshAchievements(now: Date) -> [Badge] {
        let clock = profile.clock
        let today = clock.key(for: now)
        if total(on: now) >= goal(on: now) { goalDays.insert(today) } else { goalDays.remove(today) }

        var new: [Badge] = []
        for badge in Badge.allCases {
            let met = badge.isMet(self, now: now)
            if let earned = badges[badge.rawValue] {
                if !met, clock.key(for: earned) == today { badges[badge.rawValue] = nil }
            } else if met {
                badges[badge.rawValue] = now
                new.append(badge)
            }
        }
        return new
    }
}
