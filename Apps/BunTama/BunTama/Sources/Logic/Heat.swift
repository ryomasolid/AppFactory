import Foundation

/// 発情の強さ。きょうをふくむ直近7日のうち、サインが見えた日の数で見る。
enum Heat {
    enum Level: Int, Comparable {
        case calm, mild, strong
        static func < (a: Level, b: Level) -> Bool { a.rawValue < b.rawValue }
    }

    struct Read: Equatable {
        var days: Int
        var level: Level
        /// 直近3日に大きなフン（メスの産卵が近いサイン）。
        var layingSoon: Bool
        /// よく出るサイン（多い順・最大3つ）。
        var top: [HeatSign]
    }

    static func level(days: Int) -> Level {
        switch days {
        case ..<2: .calm
        case 2...4: .mild
        default: .strong
        }
    }

    static func label(_ l: Level) -> String {
        switch l {
        case .calm: "落ちついている"
        case .mild: "発情ぎみ"
        case .strong: "発情中"
        }
    }

    static func read(_ marks: [SignMark], now: Date) -> Read {
        let today = Calendar.current.startOfDay(for: now)
        let week = marks.filter { !$0.signs.isEmpty && (0...6).contains(Days.between($0.day, today)) }
        var count: [HeatSign: Int] = [:]
        for m in week { for s in m.signs { count[s, default: 0] += 1 } }
        let top = count.sorted { $0.value != $1.value ? $0.value > $1.value : $0.key.rawValue < $1.key.rawValue }.prefix(3).map(\.key)
        let soon = week.contains { $0.signs.contains(.bigDropping) && Days.between($0.day, today) <= 2 }
        return Read(days: week.count, level: level(days: week.count), layingSoon: soon, top: Array(top))
    }

    /// 発情をおさえるためにできること（いまの暮らしから当てはまるものだけ）。
    static func tips(daylight: Double, hasNest: Bool, gainRatio: Double?) -> [String] {
        var out: [String] = []
        if daylight > Daylight.goal {
            out.append("明るい時間が\(Daylight.text(daylight))。カバーを早めにかけて12時間までに")
        }
        if hasNest { out.append("つぼ巣・巣箱をいったん外す") }
        if let gainRatio, gainRatio >= 0.05 {
            out.append("体重がふえ気味。卵黄入りのえさ・アワ玉など栄養の多いものを控えめに")
        }
        out.append("背中やお腹をなでない・こもれるすき間をなくす")
        return out
    }
}
