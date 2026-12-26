import Foundation
import UserNotifications

/// お知らせは「毎日のひとこと」と「週に一度の歯チェック」。
enum Nudge {
    static func ask() async -> Bool { (try? await UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound])) ?? false }

    static func plan(daily: Bool, minute: Int, tooth: Bool, weekday: Int) {
        let c = UNUserNotificationCenter.current()
        c.removeAllPendingNotificationRequests()
        func add(_ id: String, _ title: String, _ body: String, _ at: DateComponents) {
            let n = UNMutableNotificationContent()
            (n.title, n.body, n.sound) = (title, body, .default)
            c.add(UNNotificationRequest(identifier: id, content: n, trigger: UNCalendarNotificationTrigger(dateMatching: at, repeats: true)))
        }
        if daily { add("daily", "きょうのでぐらし", "デグーたちのようすを、ひとこと残しませんか？", DateComponents(hour: minute / 60, minute: minute % 60)) }
        if tooth { add("tooth", "歯の色チェックの日", "前歯はきれいなオレンジ色ですか？ 体重もいっしょにどうぞ。", DateComponents(hour: minute / 60, minute: minute % 60, weekday: weekday)) }
    }
}
