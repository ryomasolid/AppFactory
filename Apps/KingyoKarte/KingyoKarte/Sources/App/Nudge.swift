import Foundation
import SwiftData
import UserNotifications

/// 治療中の子がいる日だけ、決まった時刻に1通（14日先まで組む）。
enum Nudge {
    static let onKey = "nudge.on"
    static let hourKey = "nudge.hour"
    private static let prefix = "kingyokarte.care."

    @MainActor
    static func refresh(_ ctx: ModelContext, now: Date = Date()) async {
        let center = UNUserNotificationCenter.current()
        let old = await center.pendingNotificationRequests().map(\.identifier).filter { $0.hasPrefix(prefix) }
        center.removePendingNotificationRequests(withIdentifiers: old)

        let d = UserDefaults.standard
        guard !Demo.on, d.bool(forKey: onKey) else { return }
        let st = await center.notificationSettings().authorizationStatus
        guard st == .authorized || st == .provisional else { return }

        let open = ((try? ctx.fetch(FetchDescriptor<Treatment>())) ?? []).filter { $0.endedOn == nil }
        guard !open.isEmpty else { return }
        let names = open.compactMap { $0.fish?.name }.joined(separator: "・")
        let hour = d.object(forKey: hourKey) as? Int ?? 20
        let cal = Calendar.current
        for n in 0..<14 {
            guard let fire = cal.date(bySettingHour: hour, minute: 0, second: 0, of: Cal.plus(n, now)), fire > now else { continue }
            let c = UNMutableNotificationContent()
            c.title = "\(names)の治療チェック"
            c.body = "水温・様子・水換えを記録しましょう。3日おきに1/3の水換えが目安です。"
            c.sound = .default
            let when = cal.dateComponents([.year, .month, .day, .hour, .minute], from: fire)
            try? await center.add(UNNotificationRequest(identifier: prefix + "\(n)", content: c, trigger: UNCalendarNotificationTrigger(dateMatching: when, repeats: false)))
        }
    }

    static func ask() async -> Bool {
        (try? await UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound])) ?? false
    }
}
