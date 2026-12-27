import Foundation
import UserNotifications

/// お知らせは2つ。毎日の記録と、安静の区切りの日。
enum WalkBell {
    static func allow() async -> Bool { (try? await UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound])) ?? false }

    @MainActor static func reset(on: Bool, minute: Int, pups: [Pup]) {
        let c = UNUserNotificationCenter.current()
        c.removeAllPendingNotificationRequests()
        guard on, !pups.isEmpty, !Studio.on else { return }
        let names = pups.count == 1 ? pups[0].name : "みんな"
        add(c, "daily", "きょうの\(names)は？", "歩き方と散歩を、ひとつだけでも残しておきましょう。", DateComponents(hour: minute / 60, minute: minute % 60), true)
        for p in pups {
            guard let r = p.resting else { continue }
            let end = Stamp.move(r.start, r.days)
            guard end > Stamp.today else { continue }
            add(c, "rest-\(p.uid)", "\(p.name)の安静、予定の日です", "散歩を始めてよいか、獣医さんに確かめましょう。", DateComponents(year: end / 10000, month: end / 100 % 100, day: end % 100, hour: 9), false)
        }
    }

    private static func add(_ c: UNUserNotificationCenter, _ id: String, _ title: String, _ body: String, _ at: DateComponents, _ again: Bool) {
        let n = UNMutableNotificationContent()
        (n.title, n.body, n.sound) = (title, body, .default)
        c.add(UNNotificationRequest(identifier: id, content: n, trigger: UNCalendarNotificationTrigger(dateMatching: at, repeats: again)))
    }
}
