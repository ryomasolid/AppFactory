import Foundation
import UserNotifications

/// 夜の「きょう、間食した？」のお知らせ。記録ずみの日には鳴らさない。
/// くり返し通知だと記録した日にも鳴ってしまうので、日ごとの通知を 2 週間ぶん置き、開くたび・記録するたびに置き直す。
enum EveningBell {
    static let onKey = "bell.on"
    /// 鳴らす時刻（0:00 からの分）。
    static let minuteKey = "bell.minute"
    static let defaultMinute = 21 * 60
    static let daysAhead = 14

    struct Ring: Equatable {
        var at: Date
        var text: String
    }

    /// これから鳴らす予定。きょうは、まだ記録がなく時刻も過ぎていないときだけ入る。
    static func rings(entries: [String: DayEntry], minute: Int, now: Date, calendar: Calendar = .current) -> [Ring] {
        let today = calendar.startOfDay(for: now)
        let streak = Streak.current(entries, today: now, calendar: calendar)
        return (0..<daysAhead).compactMap { offset in
            guard let day = calendar.date(byAdding: .day, value: offset, to: today),
                  let at = calendar.date(bySettingHour: minute / 60, minute: minute % 60, second: 0, of: day),
                  at > now,
                  entries[DayKey.of(day, calendar: calendar)]?.status ?? .none == .none
            else { return nil }
            // 連続日数は、きょうの通知でだけ正しく言える（あしたより先は、まだ分からない）。
            let text = offset == 0 && streak > 0
                ? "\(streak)日つづいています。きょうの分もタップで記録しましょう。"
                : "しなかった・しちゃった、どちらかをタップするだけ。"
            return Ring(at: at, text: text)
        }
    }

    static func askPermission() async -> Bool {
        (try? await UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound])) ?? false
    }

    /// 置き直しの順番。途中で次の置き直しが始まったら、古いほうは続きを置かない（記録ずみの日が残らないように）。
    @MainActor private static var turn = 0

    @MainActor
    static func reset(for book: SnackBook, defaults: UserDefaults = .standard) async {
        guard !Sample.isOn, !book.isWaitingForFile else { return }
        turn += 1
        let mine = turn
        let center = UNUserNotificationCenter.current()
        center.removeAllPendingNotificationRequests()
        guard defaults.bool(forKey: onKey) else { return }
        let minute = defaults.object(forKey: minuteKey) as? Int ?? defaultMinute
        for ring in rings(entries: book.entries, minute: minute, now: .now) {
            guard mine == turn else { return }
            let content = UNMutableNotificationContent()
            content.title = "きょう、間食した？"
            content.body = ring.text
            content.sound = .default
            let parts = Calendar.current.dateComponents([.year, .month, .day, .hour, .minute], from: ring.at)
            try? await center.add(UNNotificationRequest(
                identifier: "bell-\(DayKey.of(ring.at))",
                content: content,
                trigger: UNCalendarNotificationTrigger(dateMatching: parts, repeats: false)
            ))
        }
    }
}
