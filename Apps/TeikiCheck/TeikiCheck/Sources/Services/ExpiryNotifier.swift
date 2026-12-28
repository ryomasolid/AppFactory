import Foundation
import UserNotifications

/// 保存した定期の期限を端末内の通知で知らせる。
enum ExpiryNotifier {
    private static let offsets = [7, 1, 0]

    static func requestPermission() async -> Bool {
        (try? await UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound])) ?? false
    }

    static func cancel(_ alarmID: String?) {
        guard let alarmID else { return }
        UNUserNotificationCenter.current()
            .removePendingNotificationRequests(withIdentifiers: offsets.map { "expiry.\(alarmID).\($0)" })
    }

    static func schedule(alarmID: String, routeName: String, expiry: Date) async {
        cancel(alarmID)
        for item in PassExpiry.reminders(for: expiry) {
            let content = UNMutableNotificationContent()
            content.title = item.daysBefore == 0 ? "定期の期限は きょうまで" : "定期の期限まで あと\(item.daysBefore)日"
            content.body = "「\(routeName)」の更新の時期です。次も定期がお得か、いまの通勤日数で確かめましょう。"
            content.sound = .default
            let parts = Calendar.current.dateComponents([.year, .month, .day, .hour, .minute], from: item.fire)
            let trigger = UNCalendarNotificationTrigger(dateMatching: parts, repeats: false)
            try? await UNUserNotificationCenter.current()
                .add(UNNotificationRequest(identifier: "expiry.\(alarmID).\(item.daysBefore)", content: content, trigger: trigger))
        }
    }
}
