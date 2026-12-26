import Foundation
import UserNotifications

/// お知らせは3つ：たまごひろい・明かりを消す時間・ふ化の日程。
@MainActor enum Chirp {
    static func ask() async -> Bool { (try? await UNUserNotificationCenter.current().requestAuthorization(options: [.sound, .alert])) == true }

    static func reset(_ data: CoopData) {
        let c = UNUserNotificationCenter.current(), d = UserDefaults.standard
        c.removeAllPendingNotificationRequests()
        func ring(_ id: String, _ title: String, _ body: String, _ when: DateComponents, _ again: Bool) {
            let m = UNMutableNotificationContent()
            m.title = title; m.body = body; m.sound = .default
            c.add(.init(identifier: id, content: m, trigger: UNCalendarNotificationTrigger(dateMatching: when, repeats: again)))
        }
        if d.bool(forKey: "chirp.eggs") { let m = d.object(forKey: "chirp.eggs.at") as? Int ?? 1080; ring("eggs", "たまごは ありましたか？", "ひろった数を、ころたまに残しましょう。", .init(hour: m / 60, minute: m % 60), true) }
        if d.bool(forKey: "chirp.light") { ring("light", "明かりを消す時間です", "うずらたちも、おやすみなさい。", .init(hour: data.light.off / 60, minute: data.light.off % 60), true) }
        if d.bool(forKey: "chirp.hatch") {
            for k in data.clutches where k.born == nil {
                for s in Warmth.steps.dropFirst() {
                    var w = Date.cal.dateComponents([.year, .month, .day], from: k.start.plus(s.day)); w.hour = 9
                    if let t = Date.cal.date(from: w), t > Date() { ring("hatch-\(k.id)-\(s.day)", s.title, s.text, w, false) }
                }
            }
        }
    }
}
