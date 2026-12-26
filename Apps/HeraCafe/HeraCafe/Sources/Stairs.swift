import Foundation

/// いまの量から目標まで、1週間ごとに1段ずつ下りる計画。
struct Stairs: Codable, Equatable {
    var start: Int
    var base: Int
    var goal: Int
    /// 1段で減らす量（はじめの量に対する％）。
    var percent: Int
    /// 「もう1週このまま」を押した段と、のばした週の数。
    var stays: [Int: Int] = [:]

    struct Step: Equatable, Identifiable {
        var id: Int
        var from: Int
        /// 最後の段は終わりがない。
        var until: Int?
        var limit: Int
    }

    /// 5mg きざみ。小さすぎて進まないことがないよう、最低 5mg。
    var drop: Int { max(5, Int((Double(base * percent) / 500).rounded()) * 5) }

    var steps: [Step] {
        var out: [Step] = []
        var day = start, k = 0
        while true {
            // はじめの週から1段下げる。
            var limit = max(goal, base - drop * (k + 1))
            // 目標まで半段もないなら、まとめて下りる。
            if (limit - goal) * 2 < drop { limit = goal }
            if limit <= goal {
                out.append(Step(id: k, from: day, until: nil, limit: max(goal, 0)))
                return out
            }
            let days = 7 * (1 + (stays[k] ?? 0))
            out.append(Step(id: k, from: day, until: day + days - 1, limit: limit))
            day += days
            k += 1
        }
    }

    func step(on day: Int) -> Step? { steps.last { $0.from <= day } }

    var arrival: Int { steps.last!.from }

    mutating func stay(on day: Int) {
        guard let s = step(on: day), s.until != nil else { return }
        stays[s.id, default: 0] += 1
    }
}

/// 日付を、暦の年月日から決まる通し番号であらわす（時差で日がずれない）。
enum DayNo {
    private static let utc: Calendar = {
        var c = Calendar(identifier: .gregorian)
        c.timeZone = TimeZone(identifier: "UTC")!
        return c
    }()
    private static let here = Calendar(identifier: .gregorian)

    static func of(_ d: Date, calendar: Calendar = here) -> Int {
        let p = calendar.dateComponents([.year, .month, .day], from: d)
        let u = utc.date(from: DateComponents(year: p.year, month: p.month, day: p.day))!
        return Int((u.timeIntervalSince1970 / 86400).rounded(.down))
    }

    static func parts(_ n: Int) -> DateComponents {
        utc.dateComponents([.year, .month, .day, .weekday], from: Date(timeIntervalSince1970: Double(n) * 86400))
    }

    /// 端末の時間でその日の正午。
    static func noon(_ n: Int) -> Date {
        let p = parts(n)
        return here.date(from: DateComponents(year: p.year, month: p.month, day: p.day, hour: 12))!
    }

    static func md(_ n: Int) -> String { let p = parts(n); return "\(p.month!)/\(p.day!)" }

    static func full(_ n: Int) -> String {
        let p = parts(n)
        return "\(p.month!)月\(p.day!)日(\(["日", "月", "火", "水", "木", "金", "土"][p.weekday! - 1]))"
    }

    static func minutes(_ d: Date) -> Int {
        let p = here.dateComponents([.hour, .minute], from: d)
        return p.hour! * 60 + p.minute!
    }
}
