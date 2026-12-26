import Foundation
import UserNotifications

/// 毎日くり返すお知らせは2つだけ：日記と、寝る前の明かり。
enum Chime: String, CaseIterable {
    case diary, lamp

    var onKey: String { "chime.\(rawValue).on" }
    var minuteKey: String { "chime.\(rawValue).minute" }
    var firstMinute: Int { self == .diary ? 20 * 60 : 21 * 60 + 30 }
    var title: String { self == .diary ? "日記のお知らせ" : "おやすみ前の明かり" }
    private var text: String { self == .diary ? "きょうのとさかは、どんなようすでしたか？" : "小さな明かりはついていますか？ ケージのまわりもひと目見てあげましょう。" }

    static func permit() async -> Bool {
        (try? await UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound])) ?? false
    }

    func apply() {
        let center = UNUserNotificationCenter.current()
        center.removePendingNotificationRequests(withIdentifiers: [rawValue])
        guard UserDefaults.standard.bool(forKey: onKey) else { return }
        let minute = UserDefaults.standard.object(forKey: minuteKey) as? Int ?? firstMinute
        let content = UNMutableNotificationContent()
        content.title = title
        content.body = text
        content.sound = .default
        let when = DateComponents(hour: minute / 60, minute: minute % 60)
        center.add(UNNotificationRequest(identifier: rawValue, content: content, trigger: UNCalendarNotificationTrigger(dateMatching: when, repeats: true)))
    }
}
