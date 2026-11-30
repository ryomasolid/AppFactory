import Foundation

/// 種類（絵の色に使う）。
enum Kind: String, CaseIterable, Identifiable {
    case purple, crying, bigCrying, small, sakishima, other
    var id: String { rawValue }

    var label: String {
        switch self {
        case .purple: "ムラサキオカヤドカリ"
        case .crying: "ナキオカヤドカリ"
        case .bigCrying: "オオナキオカヤドカリ"
        case .small: "コムラサキオカヤドカリ"
        case .sakishima: "サキシマオカヤドカリ"
        case .other: "そのほか"
        }
    }

    var short: String {
        switch self {
        case .purple: "ムラサキ"
        case .crying: "ナキ"
        case .bigCrying: "オオナキ"
        case .small: "コムラサキ"
        case .sakishima: "サキシマ"
        case .other: "そのほか"
        }
    }
}

/// 大きさ（貝殻の口のはば）。潜るのに要る砂の深さが変わる。
enum Size: String, CaseIterable, Identifiable {
    case small, medium, large
    var id: String { rawValue }

    var label: String {
        switch self {
        case .small: "小（口 1cm まで）"
        case .medium: "中（口 1〜2cm）"
        case .large: "大（口 2cm 以上）"
        }
    }

    var short: String {
        switch self {
        case .small: "小"
        case .medium: "中"
        case .large: "大"
        }
    }

    /// 脱皮で潜るのに要る砂の深さ（cm）。
    var needDepth: Double {
        switch self {
        case .small: 6
        case .medium: 10
        case .large: 15
        }
    }
}

/// 水皿。オカヤドカリは真水と海水の両方を飲む。
enum Dish: String, CaseIterable, Identifiable {
    case both, fresh, salt
    var id: String { rawValue }

    var label: String {
        switch self {
        case .both: "両方"
        case .fresh: "真水だけ"
        case .salt: "海水だけ"
        }
    }

    var fresh: Bool { self != .salt }
    var salt: Bool { self != .fresh }
}

enum Bite: String, CaseIterable, Identifiable {
    case pellet, fruit, veggie, fish, nuts, leaf
    var id: String { rawValue }

    var label: String {
        switch self {
        case .pellet: "専用フード"
        case .fruit: "くだもの"
        case .veggie: "野菜"
        case .fish: "にぼし・えび"
        case .nuts: "ナッツ・ごま"
        case .leaf: "落ち葉・木"
        }
    }
}

/// 触角。
enum Feeler: String, CaseIterable, Identifiable {
    case busy, slow
    var id: String { rawValue }

    var label: String {
        switch self {
        case .busy: "よく動く"
        case .slow: "動きが鈍い"
        }
    }

    var weight: Int { self == .busy ? 0 : 1 }
}

/// 脚・からだ。
enum Leg: String, CaseIterable, Identifiable {
    case whole, lost, naked
    var id: String { rawValue }

    var label: String {
        switch self {
        case .whole: "そろっている"
        case .lost: "脚が欠けた"
        case .naked: "貝から出ている"
        }
    }

    var weight: Int {
        switch self {
        case .whole: 0
        case .lost: 1
        case .naked: 2
        }
    }
}

/// ようす。
enum Mood: String, CaseIterable, Identifiable {
    case roaming, hiding, limp
    var id: String { rawValue }

    var label: String {
        switch self {
        case .roaming: "歩きまわる"
        case .hiding: "じっと隠れる"
        case .limp: "貝からだらり"
        }
    }

    var weight: Int {
        switch self {
        case .roaming, .hiding: 0
        case .limp: 2
        }
    }
}

// MARK: - 計算用

struct AirMark: Equatable {
    var at: Date
    var temp: Double
    var humid: Double
}

struct DishMark: Equatable {
    var at: Date
    var which: Dish
}

struct SnackMark: Equatable {
    var at: Date
    var menu: Bite
}

struct DigMark: Equatable {
    var down: Date
    var up: Date?
}

struct PeekMark: Equatable {
    var day: Date
    var feeler: Feeler?
    var leg: Leg?
    var mood: Mood?

    var weight: Int { [feeler?.weight, leg?.weight, mood?.weight].compactMap { $0 }.max() ?? 0 }
}

enum Days {
    static var cal: Calendar { Calendar.current }
    static func plus(_ n: Int, _ d: Date) -> Date { cal.date(byAdding: .day, value: n, to: d)! }
    static func count(_ a: Date, _ b: Date) -> Int {
        cal.dateComponents([.day], from: cal.startOfDay(for: a), to: cal.startOfDay(for: b)).day ?? 0
    }
    static func same(_ a: Date, _ b: Date) -> Bool { cal.isDate(a, inSameDayAs: b) }
    static func floor(_ d: Date) -> Date { cal.startOfDay(for: d) }
}
