import Foundation

/// 定期の期限（最後に使える日）の計算。
enum PassExpiry {
    /// 期限まであと何日か。当日は 0、過ぎていたらマイナス。
    static func daysLeft(until expiry: Date, now: Date = .now, calendar: Calendar = .current) -> Int {
        calendar.dateComponents([.day], from: calendar.startOfDay(for: now), to: calendar.startOfDay(for: expiry)).day ?? 0
    }

    static func label(daysLeft: Int) -> String {
        switch daysLeft {
        case ..<0: "期限切れ"
        case 0: "きょうまで"
        default: "あと\(daysLeft)日"
        }
    }

    /// 続けて買ったときの次の期限。期限の翌日から始まり、期間の月数ぶん使える。
    static func renewed(from expiry: Date, months: Int, calendar: Calendar = .current) -> Date {
        let start = calendar.date(byAdding: .day, value: 1, to: calendar.startOfDay(for: expiry)) ?? expiry
        let nextStart = calendar.date(byAdding: .month, value: months, to: start) ?? start
        return calendar.date(byAdding: .day, value: -1, to: nextStart) ?? nextStart
    }

    /// お知らせする時刻：7日前・前日・当日の朝8時。過ぎたものは入れない。
    static func reminders(for expiry: Date, now: Date = .now, calendar: Calendar = .current) -> [(daysBefore: Int, fire: Date)] {
        [7, 1, 0].compactMap { back in
            guard let day = calendar.date(byAdding: .day, value: -back, to: calendar.startOfDay(for: expiry)),
                  let fire = calendar.date(bySettingHour: 8, minute: 0, second: 0, of: day),
                  fire > now
            else { return nil }
            return (back, fire)
        }
    }
}
