import Foundation
import SwiftData
import UserNotifications

/// お知らせ：最後のおしっこから20時間たっても次の記録がないとき（猫ごと）と、毎晩の記録の声かけ。
enum Reminder {
    static let onKey = "reminder.on"
    static let eveningKey = "reminder.evening"
    static let gapHours = 20.0

    @MainActor
    static func refresh(_ ctx: ModelContext, now: Date = Date()) async {
        let center = UNUserNotificationCenter.current()
        let pending = await center.pendingNotificationRequests().map(\.identifier).filter { $0.hasPrefix("chikko-") }
        center.removePendingNotificationRequests(withIdentifiers: pending)
        let store = UserDefaults.standard
        guard !Preview.on, store.bool(forKey: onKey) else { return }
        let auth = await center.notificationSettings().authorizationStatus
        guard auth == .authorized || auth == .provisional else { return }

        let cats = (try? ctx.fetch(FetchDescriptor<Cat>(sortBy: [SortDescriptor(\.order)]))) ?? []
        for cat in cats {
            guard let last = cat.visitMarks.filter(\.deposit.isPee).map(\.at).max() else { continue }
            let fire = last.addingTimeInterval(gapHours * 3600)
            guard fire > now else { continue }
            let c = UNMutableNotificationContent()
            c.title = "\(cat.name)のおしっこ、出ていますか？"
            c.body = "最後の記録から\(Int(gapHours))時間たちました。トイレを見て、出ていたら記録しましょう。24時間出ていなければ動物病院へ。"
            c.sound = .default
            let trigger = UNTimeIntervalNotificationTrigger(timeInterval: fire.timeIntervalSince(now), repeats: false)
            try? await center.add(UNNotificationRequest(identifier: "chikko-gap-\(cat.key.uuidString)", content: c, trigger: trigger))
        }

        let hour = store.object(forKey: eveningKey) as? Int ?? 21
        let c = UNMutableNotificationContent()
        c.title = "トイレそうじのついでに"
        c.body = "きょうのおしっこの回数と大きさ、つけましたか？"
        c.sound = .default
        try? await center.add(UNNotificationRequest(identifier: "chikko-evening", content: c, trigger: UNCalendarNotificationTrigger(dateMatching: DateComponents(hour: hour, minute: 0), repeats: true)))
    }

    static func request() async -> Bool {
        (try? await UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound])) ?? false
    }
}
