import Foundation

/// 羽の色（品種）。
enum Plumage: String, CaseIterable, Identifiable {
    case sakura, white, silver, cinnamon, cream, normal, other
    var id: String { rawValue }

    var label: String {
        switch self {
        case .sakura: "桜文鳥"
        case .white: "白文鳥"
        case .silver: "シルバー文鳥"
        case .cinnamon: "シナモン文鳥"
        case .cream: "クリーム文鳥"
        case .normal: "ノーマル文鳥"
        case .other: "そのほか"
        }
    }
}

enum BirdSex: String, CaseIterable, Identifiable {
    case female, male, unknown
    var id: String { rawValue }

    var label: String {
        switch self {
        case .female: "メス"
        case .male: "オス"
        case .unknown: "わからない"
        }
    }
}

/// 発情のサイン。メスに多いもの・オスに多いもの・どちらにも出るもの。
enum HeatSign: String, CaseIterable, Identifiable {
    case tailUp, nesting, hiding, bigDropping, song, courtHand, rubbing, cranky
    var id: String { rawValue }

    enum Who { case female, male, both }

    var who: Who {
        switch self {
        case .tailUp, .hiding, .bigDropping: .female
        case .song: .male
        case .nesting, .courtHand, .rubbing, .cranky: .both
        }
    }

    var label: String {
        switch self {
        case .tailUp: "しっぽを上げてふるわせる"
        case .nesting: "紙や草を運ぶ・ちぎる"
        case .hiding: "暗いすき間・巣にこもる"
        case .bigDropping: "大きなフンをする"
        case .song: "さえずり・ダンスが多い"
        case .courtHand: "手や物に求愛する"
        case .rubbing: "お尻をこすりつける"
        case .cranky: "気が荒い・よくかむ"
        }
    }

    var short: String {
        switch self {
        case .tailUp: "しっぽ"
        case .nesting: "巣材"
        case .hiding: "こもる"
        case .bigDropping: "大フン"
        case .song: "さえずり"
        case .courtHand: "求愛"
        case .rubbing: "こすり"
        case .cranky: "かむ"
        }
    }

    static func shown(for sex: BirdSex) -> [HeatSign] {
        allCases.filter {
            switch (sex, $0.who) {
            case (.female, .male), (.male, .female): false
            default: true
            }
        }
    }

    static func pack(_ s: Set<HeatSign>) -> String {
        allCases.filter(s.contains).map(\.rawValue).joined(separator: ",")
    }

    static func unpack(_ s: String) -> Set<HeatSign> {
        Set(s.split(separator: ",").compactMap { HeatSign(rawValue: String($0)) })
    }
}

/// 卵の殻のようす。
enum Shell: String, CaseIterable, Identifiable {
    case good, soft, broken, odd
    var id: String { rawValue }

    var label: String {
        switch self {
        case .good: "ふつう"
        case .soft: "殻がやわらかい"
        case .broken: "割れていた"
        case .odd: "小さい・形がへん"
        }
    }

    /// カルシウム不足を疑う卵。
    var weak: Bool { self == .soft || self == .odd }
}

// MARK: - 計算に使う値

struct SignMark: Equatable {
    var day: Date
    var signs: Set<HeatSign>
}

struct Laying: Equatable {
    var at: Date
    var shell: Shell
}

struct SitSpan: Equatable {
    var from: Date
    var until: Date?
}

struct MoultSpan: Equatable {
    var from: Date
    var until: Date?
}

struct GramPoint: Equatable {
    var at: Date
    var g: Double
}

struct LightEntry: Equatable {
    var day: Date
    var on: Date?
    var off: Date?
}

/// 日付の足し引き。
enum Days {
    static var cal: Calendar { Calendar.current }

    static func add(_ n: Int, to d: Date) -> Date { cal.date(byAdding: .day, value: n, to: d)! }

    /// a の日から b の日まで、カレンダーで何日か。
    static func between(_ a: Date, _ b: Date) -> Int {
        cal.dateComponents([.day], from: cal.startOfDay(for: a), to: cal.startOfDay(for: b)).day ?? 0
    }

    static func at(minutes: Int, on d: Date) -> Date {
        cal.date(bySettingHour: minutes / 60, minute: minutes % 60, second: 0, of: d)!
    }

    static func minutes(of d: Date) -> Int {
        let c = cal.dateComponents([.hour, .minute], from: d)
        return (c.hour ?? 0) * 60 + (c.minute ?? 0)
    }
}
