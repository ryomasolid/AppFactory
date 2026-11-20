import Foundation

enum Age {
    static func months(from base: Date, to now: Date, calendar: Calendar = .current) -> Int {
        max(calendar.dateComponents([.month], from: base, to: now).month ?? 0, 0)
    }

    static func text(months: Int) -> String {
        let y = months / 12, m = months % 12
        if y == 0 { return "\(m)か月" }
        return m == 0 ? "\(y)歳" : "\(y)歳\(m)か月"
    }
}
