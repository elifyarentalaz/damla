import Foundation
import UserNotifications

@MainActor
enum NotificationService {
    private static var pending: Task<Void, Never>?

    static func requestPermission() async -> Bool {
        (try? await UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound])) ?? false
    }

    static func isDenied() async -> Bool {
        await UNUserNotificationCenter.current().notificationSettings().authorizationStatus == .denied
    }

    static func reschedule(_ data: WaterData, now: Date) {
        let center = UNUserNotificationCenter.current()
        let previous = pending
        previous?.cancel()
        pending = Task {
            await previous?.value // Eski ve yeni plan birbirine karışmasın.
            if Task.isCancelled { return }
            center.removeAllPendingNotificationRequests()
            guard data.onboarded, data.profile.remindersOn else { return }

            let clock = data.profile.clock
            let total = data.total(on: now), goal = data.goal(on: now)
            let plan = data.reminderPlan(now: now)
            for (i, reminder) in plan.enumerated() {
                if Task.isCancelled { return }
                let content = UNMutableNotificationContent()
                content.title = String(localized: "Time for some water 💧")
                content.body = reminder.isToday
                    ? String(localized: "\((goal - total).waterText) left to reach today's goal.")
                    : String(localized: "A glass now keeps you on track for today.")
                content.sound = .default
                let parts = clock.calendar.dateComponents([.year, .month, .day, .hour, .minute], from: reminder.date)
                let trigger = UNCalendarNotificationTrigger(dateMatching: parts, repeats: false)
                try? await center.add(UNNotificationRequest(identifier: "water-\(i)", content: content, trigger: trigger))
            }
        }
    }
}
