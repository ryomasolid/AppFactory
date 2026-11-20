import Foundation
import SwiftData
import UserNotifications

/// 朝のお知らせ。これから1週間ぶんを、記録が変わるたびに組みなおす。
enum Nudges {
    static let onKey = "nudges.on"
    static let hourKey = "nudges.hour"
    static let defaultHour = 8
    private static let ids = (0..<7).map { "usamogu-day-\($0)" }

    @MainActor
    static func reschedule(_ context: ModelContext, now: Date = Date()) async {
        let center = UNUserNotificationCenter.current()
        center.removePendingNotificationRequests(withIdentifiers: ids)
        let prefs = UserDefaults.standard
        guard !Demo.isOn, prefs.bool(forKey: onKey) else { return }
        let auth = await center.notificationSettings().authorizationStatus
        guard auth == .authorized || auth == .provisional else { return }

        let cal = Calendar.current
        let hour = prefs.object(forKey: hourKey) as? Int ?? defaultHour
        let bunnies = (try? context.fetch(FetchDescriptor<Bunny>(sortBy: [SortDescriptor(\.order)]))) ?? []
        guard !bunnies.isEmpty else { return }

        for (offset, id) in ids.enumerated() {
            guard let day = cal.date(byAdding: .day, value: offset, to: cal.startOfDay(for: now)),
                  let fire = cal.date(bySettingHour: hour, minute: 0, second: 0, of: day),
                  fire > now else { continue }
            var chores: [String] = []
            for b in bunnies {
                let months = Age.months(from: b.birthBase, to: day, calendar: cal)
                var last: [GroomKind: Date] = [:]
                for kind in GroomKind.allCases { last[kind] = b.lastGrooming(kind) }
                let due = GroomPlan.list(last: last, longCoat: b.breed.longCoat, molting: b.activeMolt != nil, ageMonths: months, now: day, calendar: cal)
                // すぎたものは、当日ときょうだけ知らせる（毎朝くり返さない）。
                let names = due.filter { $0.daysLeft == 0 || (offset == 0 && $0.daysLeft < 0) }.map(\.kind.label)
                if !names.isEmpty { chores.append("\(b.name)：\(names.joined(separator: "・"))") }
            }

            let content = UNMutableNotificationContent()
            content.title = "おはようございます。うんち、出てますか？"
            content.body = chores.isEmpty
                ? "ペレット・牧草・うんちを見て、おなかチェックをつけましょう。"
                : "おなかチェックと、きょうのお手入れ。\n" + chores.joined(separator: "\n")
            content.sound = .default
            let when = cal.dateComponents([.year, .month, .day, .hour, .minute], from: fire)
            try? await center.add(UNNotificationRequest(identifier: id, content: content, trigger: UNCalendarNotificationTrigger(dateMatching: when, repeats: false)))
        }
    }

    static func requestAuth() async -> Bool {
        (try? await UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound])) ?? false
    }
}
