import Foundation
import UserNotifications

enum Bells {
    static let bathEnd = "bath-end"
    static let room = "room-check"
    static let limit = 15 * 60

    static func allow() async -> Bool {
        (try? await UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound])) ?? false
    }

    /// 砂浴びをはじめて15分で知らせる。許可がなければ何も起きない。
    static func bathStarted(name: String) {
        let c = UNMutableNotificationContent()
        c.title = "砂浴び15分です"
        c.body = "\(name)の砂を片づけて、タイマーを止めましょう。"
        c.sound = .default
        UNUserNotificationCenter.current().add(UNNotificationRequest(identifier: bathEnd, content: c, trigger: UNTimeIntervalNotificationTrigger(timeInterval: TimeInterval(limit), repeats: false)))
    }

    static func bathStopped() { UNUserNotificationCenter.current().removePendingNotificationRequests(withIdentifiers: [bathEnd]) }

    /// えらんだ時刻に毎日。暑くなる前に部屋を見るため。
    static func setRoom(on: Bool, hour: Int) {
        let center = UNUserNotificationCenter.current()
        center.removePendingNotificationRequests(withIdentifiers: [room])
        guard on else { return }
        let c = UNMutableNotificationContent()
        c.title = "おへやの暑さチェック"
        c.body = "温度計と湿度計を見て、すなもふに入れておきましょう。"
        c.sound = .default
        center.add(UNNotificationRequest(identifier: room, content: c, trigger: UNCalendarNotificationTrigger(dateMatching: DateComponents(hour: hour), repeats: true)))
    }
}
