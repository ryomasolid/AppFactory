import Foundation

/// きょうの画面に出す気づき。
struct Notice: Identifiable, Equatable {
    enum Level: Int, Comparable {
        case hint = 0, caution = 1, urgent = 2
        static func < (a: Level, b: Level) -> Bool { a.rawValue < b.rawValue }
    }

    let level: Level
    let headline: String
    let detail: String
    var id: String { headline }
}

extension Array where Element == Notice {
    /// 急ぎを上に。同じ重さなら出てきた順。
    var ranked: [Notice] {
        enumerated().sorted { a, b in
            a.element.level != b.element.level ? a.element.level > b.element.level : a.offset < b.offset
        }.map(\.element)
    }
}

/// すごしやすい温度の幅（設定で変えられる）。
struct Comfort: Equatable {
    var low: Double = 24
    var high: Double = 29

    static let lowKey = "comfort.low"
    static let highKey = "comfort.high"

    static var saved: Comfort {
        let d = UserDefaults.standard
        let lo = d.object(forKey: lowKey) as? Double ?? 24
        let hi = d.object(forKey: highKey) as? Double ?? 29
        return Comfort(low: lo, high: max(hi, lo + 1))
    }

    func band(_ c: Double) -> TempBand {
        if c < Warmth.torporLine { return .torpor }
        if c < low { return .cool }
        if c >= Warmth.heatLine { return .heat }
        if c > high { return .warm }
        return .good
    }
}

enum TempBand {
    case torpor, cool, good, warm, heat

    var word: String {
        switch self {
        case .torpor: "寒すぎ"
        case .cool: "低め"
        case .good: "ちょうどいい"
        case .warm: "高め"
        case .heat: "暑すぎ"
        }
    }
}
