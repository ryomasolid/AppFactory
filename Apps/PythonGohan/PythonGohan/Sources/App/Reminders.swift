import Foundation
import SwiftData
import UserNotifications

/// ごはんの日のお知らせ。何匹いても1日1通にまとめ、2週間先まで組み直す。
enum Reminders {
    static let onKey = "remind.on"
    static let hourKey = "remind.hour"
    private static let tag = "pythongohan.feed."

    @MainActor
    static func rebuild(_ ctx: ModelContext, now: Date = Date()) async {
        let center = UNUserNotificationCenter.current()
        let old = await center.pendingNotificationRequests().map(\.identifier).filter { $0.hasPrefix(tag) }
        center.removePendingNotificationRequests(withIdentifiers: old)

        let d = UserDefaults.standard
        guard !Demo.isOn, d.bool(forKey: onKey) else { return }
        let st = await center.notificationSettings().authorizationStatus
        guard st == .authorized || st == .provisional else { return }

        let hour = d.object(forKey: hourKey) as? Int ?? 20
        let cal = Calendar.current
        let snakes = (try? ctx.fetch(FetchDescriptor<Snake>(sortBy: [SortDescriptor(\.order)]))) ?? []
        var byDay: [Date: [String]] = [:]
        for s in snakes {
            // 脱皮前はお休み。
            if Molting.open(s.sheds, now: now) != nil { continue }
            let due = Feeding.plan(s.tries, grams: s.masses.last?.g, now: now).due
            byDay[max(due, cal.startOfDay(for: now)), default: []].append(s.name)
        }
        for (day, names) in byDay {
            guard let fire = cal.date(bySettingHour: hour, minute: 0, second: 0, of: day), fire > now,
                  fire < Days.add(15, to: now) else { continue }
            let c = UNMutableNotificationContent()
            c.title = "きょうは\(names.joined(separator: "・"))のごはんの日"
            c.body = "食べても食べなくても、記録しておくと拒食の見守りに使えます。"
            c.sound = .default
            let when = cal.dateComponents([.year, .month, .day, .hour, .minute], from: fire)
            let id = tag + ISO8601DateFormatter().string(from: day)
            try? await center.add(UNNotificationRequest(identifier: id, content: c, trigger: UNCalendarNotificationTrigger(dateMatching: when, repeats: false)))
        }
    }

    static func ask() async -> Bool {
        (try? await UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound])) ?? false
    }
}
