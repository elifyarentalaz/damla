import Foundation

struct Cup: Codable, Identifiable, Hashable {
    var id = UUID()
    var name: String
    var ml: Int
    var icon: String

    static let icons = ["drop.fill", "cup.and.saucer.fill", "mug.fill", "waterbottle.fill", "takeoutbag.and.cup.and.straw.fill"]
}

struct DrinkEntry: Codable, Identifiable, Hashable {
    var id = UUID()
    var date: Date
    var ml: Int
}

struct Profile: Codable, Equatable {
    var weightKg: Double = 65
    /// Gece yarısından itibaren dakika.
    var wakeMinutes = 8 * 60
    var sleepMinutes = 23 * 60
    var remindersOn = true
    var healthOn = false

    var clock: DayClock { DayClock(wakeMinutes: wakeMinutes, sleepMinutes: sleepMinutes) }
}

/// Uygulamanın tüm kalıcı verisi. Uygulama yazar, widget yalnızca okur.
struct WaterData: Codable {
    var profile = Profile()
    var cups: [Cup] = []
    var entries: [DrinkEntry] = []
    var manualExercise: [String: Int] = [:]
    var healthExercise: [String: Int] = [:]
    var goalDays: Set<String> = []
    var badges: [String: Date] = [:]
    var onboarded = false

    func entries(on date: Date) -> [DrinkEntry] {
        let key = profile.clock.key(for: date)
        return entries.filter { profile.clock.key(for: $0.date) == key }
    }

    func total(on date: Date) -> Int {
        entries(on: date).reduce(0) { $0 + $1.ml }
    }

    func exerciseMinutes(on date: Date) -> Int {
        let key = profile.clock.key(for: date)
        // Aynı egzersiz iki kez sayılmasın diye toplam değil, büyük olan alınır.
        return max(manualExercise[key] ?? 0, healthExercise[key] ?? 0)
    }

    func goal(on date: Date) -> Int {
        Goal.daily(weightKg: profile.weightKg, exerciseMinutes: exerciseMinutes(on: date))
    }

    func progress(on date: Date) -> Double {
        min(1, Double(total(on: date)) / Double(goal(on: date)))
    }
}

enum Goal {
    /// Yaklaşık hedef: kilo başına 33 ml, her egzersiz dakikası için 12 ml (en fazla 1 litre ek).
    static func daily(weightKg: Double, exerciseMinutes: Int) -> Int {
        let base = min(max(weightKg * 33, 1500), 3500)
        let extra = min(Double(max(exerciseMinutes, 0)) * 12, 1000)
        return Int(((base + extra) / 50).rounded()) * 50
    }
}
