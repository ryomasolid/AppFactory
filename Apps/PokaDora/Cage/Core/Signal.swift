import Foundation
import UserNotifications

/// 毎日の記録と、UVB ライトの交換日のお知らせ。
@MainActor enum Signal {
    private static var center: UNUserNotificationCenter { .current() }

    static func permit() async -> Bool { (try? await center.requestAuthorization(options: [.alert, .sound])) ?? false }

    static func arrange(_ dragons: [Dragon]) {
        let d = UserDefaults.standard
        center.removeAllPendingNotificationRequests()
        if d.bool(forKey: "bell.daily") {
            let m = d.object(forKey: "bell.minute") as? Int ?? 19 * 60
            put("daily", "きょうのひなたぼっこは？", "温度とごはんを、さっと残しましょう。", DateComponents(hour: m / 60, minute: m % 60), every: true)
        }
        guard d.bool(forKey: "bell.lamp") else { return }
        for g in dragons {
            guard let s = g.lampSince, let end = Calendar.jp.date(byAdding: .month, value: g.lampMonths, to: s) else { continue }
            for (back, text) in [(7, "UVB ライトの交換まで あと1週間です。"), (0, "UVB ライトの交換日です。")] {
                guard let day = Calendar.jp.date(byAdding: .day, value: -back, to: end) else { continue }
                var c = Calendar.jp.dateComponents([.year, .month, .day], from: day)
                c.hour = 9
                if let when = Calendar.jp.date(from: c), when > .now { put("lamp-\(g.uid)-\(back)", g.name, text, c, every: false) }
            }
        }
    }

    private static func put(_ id: String, _ title: String, _ body: String, _ at: DateComponents, every: Bool) {
        let n = UNMutableNotificationContent()
        n.title = title
        n.body = body
        n.sound = .default
        center.add(UNNotificationRequest(identifier: id, content: n, trigger: UNCalendarNotificationTrigger(dateMatching: at, repeats: every)))
    }
}
