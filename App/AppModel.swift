import SwiftUI
import WidgetKit

@MainActor @Observable
final class AppModel {
    private(set) var data: WaterData
    /// Ekranın "bugün"ü; uygulama öne gelince ve gün dönünce yenilenir.
    private(set) var now = Date()
    var newBadge: Badge?
    private(set) var notificationsDenied = false

    init() {
        data = Storage.load()
        if data.cups.isEmpty {
            data.cups = [
                Cup(name: String(localized: "Glass"), ml: 200, icon: "drop.fill"),
                Cup(name: String(localized: "Mug"), ml: 300, icon: "mug.fill"),
                Cup(name: String(localized: "Bottle"), ml: 500, icon: "waterbottle.fill"),
            ]
        }
    }

    var total: Int { data.total(on: now) }
    var goal: Int { data.goal(on: now) }
    var progress: Double { data.progress(on: now) }
    var streak: Int {
        // Bugünkü hedef henüz dolmadıysa dünkü seri hâlâ geçerlidir.
        let today = data.streak(endingOn: now)
        return today > 0 ? today : data.streak(endingOn: now.addingTimeInterval(-86_400))
    }
    var lastWeek: [(date: Date, reached: Bool)] {
        let clock = data.profile.clock
        let today = clock.window(for: now).wake
        return (0..<7).reversed().map { offset in
            let day = clock.calendar.date(byAdding: .day, value: -offset, to: today)!
            return (day, data.goalDays.contains(clock.key(for: day)))
        }
    }
    var nextReminder: ReminderPlanner.Reminder? {
        guard data.profile.remindersOn, !notificationsDenied else { return nil }
        return data.reminderPlan(now: now).first
    }
    var todayEntries: [DrinkEntry] { data.entries(on: now).sorted { $0.date > $1.date } }

    func drink(_ cup: Cup) {
        let entry = DrinkEntry(date: Date(), ml: cup.ml)
        commit { $0.entries.append(entry) }
        if data.profile.healthOn { Task { await HealthService.shared.save(entry) } }
    }

    func remove(_ entry: DrinkEntry) {
        commit { $0.entries.removeAll { $0.id == entry.id } }
        if data.profile.healthOn { Task { await HealthService.shared.delete(entry) } }
    }

    func setExercise(_ minutes: Int) {
        commit { $0.manualExercise[$0.profile.clock.key(for: Date())] = minutes }
    }

    func updateProfile(_ profile: Profile) { commit { $0.profile = profile } }

    func saveCup(_ cup: Cup) {
        commit { d in
            if let i = d.cups.firstIndex(where: { $0.id == cup.id }) { d.cups[i] = cup } else { d.cups.append(cup) }
        }
    }

    func deleteCups(at offsets: IndexSet) {
        commit { $0.cups.remove(atOffsets: offsets) }
    }

    func finishOnboarding(_ profile: Profile) async {
        _ = await NotificationService.requestPermission()
        commit { $0.profile = profile; $0.onboarded = true }
        await refresh()
    }

    func connectHealth() async {
        guard await HealthService.shared.requestAccess() else { return }
        commit { $0.profile.healthOn = true }
        await refresh()
    }

    func refresh() async {
        now = Date()
        notificationsDenied = await NotificationService.isDenied()
        guard data.onboarded else { return }
        if data.profile.healthOn {
            let clock = data.profile.clock
            let minutes = await HealthService.shared.exerciseMinutes(since: clock.dayStart(for: now))
            commit { $0.healthExercise[clock.key(for: Date())] = minutes }
        } else {
            commit { _ in }
        }
    }

    /// Her değişiklik buradan geçer: rozetler, kayıt, bildirimler ve widget hep tutarlı kalır.
    private func commit(_ change: (inout WaterData) -> Void) {
        now = Date()
        var copy = data
        change(&copy)
        let earned = copy.onboarded ? copy.refreshAchievements(now: now) : []
        data = copy
        Storage.save(copy)
        WidgetCenter.shared.reloadAllTimelines()
        NotificationService.reschedule(copy, now: now)
        if let badge = earned.last { newBadge = badge }
    }
}
