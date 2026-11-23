import Foundation
import SwiftData
import UserNotifications

/// 通知：朝と夜の「温度を見て」、お世話の日の朝9時。
enum Alarms {
    static let enabledKey = "alarms.on"
    static let morningKey = "alarms.morning"
    static let nightKey = "alarms.night"
    private static let prefix = "harinuku."

    @MainActor
    static func reschedule(_ ctx: ModelContext, now: Date = Date()) async {
        let center = UNUserNotificationCenter.current()
        let mine = await center.pendingNotificationRequests().map(\.identifier).filter { $0.hasPrefix(prefix) }
        center.removePendingNotificationRequests(withIdentifiers: mine)

        let d = UserDefaults.standard
        guard !Sample.isOn, d.bool(forKey: enabledKey) else { return }
        let status = await center.notificationSettings().authorizationStatus
        guard status == .authorized || status == .provisional else { return }

        for (key, fallback, title, body) in [
            (morningKey, 7, "明け方の温度、下がっていませんか？", "ケージの温度計を見て記録しましょう。ゆうべの様子もいっしょに。"),
            (nightKey, 22, "寝る前に温度チェック", "夜中は部屋が冷えます。ヒーターがついているか、温度は何度か見ておきましょう。"),
        ] {
            let hour = d.object(forKey: key) as? Int ?? fallback
            let c = UNMutableNotificationContent()
            c.title = title
            c.body = body
            c.sound = .default
            let trig = UNCalendarNotificationTrigger(dateMatching: DateComponents(hour: hour, minute: 0), repeats: true)
            try? await center.add(UNNotificationRequest(identifier: prefix + key, content: c, trigger: trig))
        }

        let hogs = (try? ctx.fetch(FetchDescriptor<Hedgehog>(sortBy: [SortDescriptor(\.position)]))) ?? []
        let cal = Calendar.current
        for hog in hogs {
            for slot in CarePlan.slots(lastDone: hog.lastCare) where slot.kind != .wheelWash {
                guard let due = slot.due, let fire = cal.date(bySettingHour: 9, minute: 0, second: 0, of: due), fire > now else { continue }
                let c = UNMutableNotificationContent()
                c.title = "\(hog.name)の\(slot.kind.label)の日"
                c.body = "前回から\(slot.kind.everyDays)日たちました。済んだら記録しておきましょう。"
                c.sound = .default
                let parts = cal.dateComponents([.year, .month, .day, .hour, .minute], from: fire)
                let id = "\(prefix)care.\(hog.uid.uuidString).\(slot.kind.rawValue)"
                try? await center.add(UNNotificationRequest(identifier: id, content: c, trigger: UNCalendarNotificationTrigger(dateMatching: parts, repeats: false)))
            }
        }
    }

    static func askPermission() async -> Bool {
        (try? await UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound, .badge])) ?? false
    }
}
