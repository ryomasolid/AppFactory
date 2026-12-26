import Foundation
import UserNotifications

/// お知らせ：水換えの曜日と、ふ化の見こみ日。
@MainActor enum Bell {
    static func allowed() async -> Bool { do { return try await UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound]) } catch { return false } }

    static func sync(_ tanks: [Tank]) {
        let set = UserDefaults.standard, hub = UNUserNotificationCenter.current(), minute = set.object(forKey: "bell.at") as? Int ?? 600
        hub.removeAllPendingNotificationRequests()
        func send(_ id: String, _ title: String, _ text: String, _ c: DateComponents, _ loop: Bool) {
            let m = UNMutableNotificationContent(); m.title = title; m.body = text; m.sound = .default
            hub.add(UNNotificationRequest(identifier: id, content: m, trigger: UNCalendarNotificationTrigger(dateMatching: c, repeats: loop)))
        }
        if set.bool(forKey: "bell.water") { send("water", "水換え・水質チェックの日", "エビたちの水を見てあげましょう。", DateComponents(hour: minute / 60, minute: minute % 60, weekday: set.object(forKey: "bell.weekday") as? Int ?? 1), true) }
        if set.bool(forKey: "bell.brood") {
            for t in tanks { for b in t.carrying {
                var c = Date.greg.dateComponents([.year, .month, .day], from: Forecast(b, in: t).from); (c.hour, c.minute) = (minute / 60, minute % 60)
                if let d = Date.greg.date(from: c), d > Date() { send("brood-\(b.id)", "もうすぐふ化のころです", "\(b.name)（\(t.name)）の稚エビに会えるかもしれません。", c, false) }
            } }
        }
    }
}
