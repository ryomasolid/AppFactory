import Foundation
import UserNotifications

enum Pref {
    static let nightOn = "night.on"
    static let nightMinutes = "night.minutes"
    static let onsetOn = "onset.on"
    static let onsetMonth = "onset.month"
    static let onsetDay = "onset.day"

    static var manualOnset: (month: Int, day: Int)? {
        let d = UserDefaults.standard
        guard d.bool(forKey: onsetOn) else { return nil }
        let m = d.integer(forKey: onsetMonth), day = d.integer(forKey: onsetDay)
        return m > 0 && day > 0 ? (m, day) : (2, 15)
    }
}

/// 通知はぜんぶ端末の中で予約する。
enum Bells {
    static func ask() async -> Bool {
        (try? await UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound])) ?? false
    }

    struct Pill { var id: String; var name: String; var minutes: Int }
    struct Trip { var id: String; var date: Date; var place: String }

    static func reset(filledToday: Bool, pills: [Pill], trips: [Trip], onset: Int?) async {
        let c = UNUserNotificationCenter.current()
        c.removeAllPendingNotificationRequests()
        let now = Date(), today = Ymd.key(now)
        let d = UserDefaults.standard

        if d.bool(forKey: Pref.nightOn) {
            let min = d.object(forKey: Pref.nightMinutes) as? Int ?? 1260
            for i in (filledToday ? 1 : 0)..<15 {
                await add("night-\(i)", "きょうの鼻はどうでしたか？", "くしゃみ・鼻水・鼻づまりを、ひとことだけ残しましょう。",
                          day: Ymd.add(today, i), minutes: min, now: now)
            }
        }
        // 薬は開かない日がつづいても鳴るように、毎日くり返す。
        for p in pills.prefix(30) {
            let content = text("\(p.name)の時間です", "使ったら、くしゅん帳に記録しましょう。")
            let t = UNCalendarNotificationTrigger(dateMatching: DateComponents(hour: p.minutes / 60, minute: p.minutes % 60), repeats: true)
            try? await c.add(UNNotificationRequest(identifier: "pill-\(p.id)", content: content, trigger: t))
        }
        for v in trips.filter({ $0.date > now }).prefix(8) {
            await add("visit-\(v.id)", "あしたは受診の日です", (v.place.isEmpty ? "" : v.place + "。") + "「受診メモ」を用意しておきましょう。",
                      day: Ymd.add(Ymd.key(v.date), -1), minutes: 1140, now: now)
        }
        if let onset {
            await add("onset", "もうすぐ、つらくなる時期です", "2週間後ごろから症状が出やすくなります。薬のことを早めに相談しましょう。",
                      day: Ymd.add(onset, -14), minutes: 540, now: now)
        }
    }

    private static func text(_ title: String, _ body: String) -> UNMutableNotificationContent {
        let c = UNMutableNotificationContent()
        c.title = title
        c.body = body
        c.sound = .default
        return c
    }

    private static func add(_ id: String, _ title: String, _ body: String, day: Int, minutes: Int, now: Date) async {
        let comps = DateComponents(year: day / 10000, month: day / 100 % 100, day: day % 100, hour: minutes / 60, minute: minutes % 60)
        guard let at = Ymd.cal.date(from: comps), at > now else { return }
        let t = UNCalendarNotificationTrigger(dateMatching: comps, repeats: false)
        try? await UNUserNotificationCenter.current().add(UNNotificationRequest(identifier: id, content: text(title, body), trigger: t))
    }
}
