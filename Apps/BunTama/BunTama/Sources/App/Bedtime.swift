import Foundation
import UserNotifications

/// 「カバーをかける時間」のお知らせ。ふだんの暗くする時刻に毎日1通。
enum Bedtime {
    static let onKey = "bedtime.on"
    private static let id = "buntama.bedtime"

    static func schedule() async {
        let center = UNUserNotificationCenter.current()
        center.removePendingNotificationRequests(withIdentifiers: [id])
        guard !Sample.isOn, UserDefaults.standard.bool(forKey: onKey) else { return }
        let st = await center.notificationSettings().authorizationStatus
        guard st == .authorized || st == .provisional else { return }

        let off = Schedule.plan.off
        let c = UNMutableNotificationContent()
        c.title = "おやすみの時間です"
        c.body = "カバーをかけて暗くしたら「おやすみ」を押してください。明るい時間は12時間までが目安です。"
        c.sound = .default
        let when = DateComponents(hour: off / 60, minute: off % 60)
        try? await center.add(UNNotificationRequest(identifier: id, content: c, trigger: UNCalendarNotificationTrigger(dateMatching: when, repeats: true)))
    }

    static func ask() async -> Bool {
        (try? await UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound])) ?? false
    }
}
