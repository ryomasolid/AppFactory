import Foundation

/// 毛色（絵の色に使う）。
enum Coat: String, CaseIterable, Identifiable {
    case normal, leucistic, whiteFace, platinum, mosaic, other
    var id: String { rawValue }

    var label: String {
        switch self {
        case .normal: "ノーマル"
        case .leucistic: "リューシスティック"
        case .whiteFace: "ホワイトフェイス"
        case .platinum: "プラチナ"
        case .mosaic: "モザイク"
        case .other: "そのほか"
        }
    }
}

enum Gender: String, CaseIterable, Identifiable {
    case male, female, unknown
    var id: String { rawValue }

    var label: String {
        switch self {
        case .male: "オス"
        case .female: "メス"
        case .unknown: "不明"
        }
    }
}

/// 食べ残し。
enum Leftover: String, CaseIterable, Identifiable {
    case none, some, most
    var id: String { rawValue }

    var label: String {
        switch self {
        case .none: "完食"
        case .some: "少し残した"
        case .most: "ほとんど残した"
        }
    }
}

/// 鳴き声。
enum Voice: String, CaseIterable, Identifiable {
    case quiet, bark, chirp, crab
    var id: String { rawValue }

    var label: String {
        switch self {
        case .quiet: "静か"
        case .bark: "ワンワン"
        case .chirp: "キュッキュ"
        case .crab: "ジコジコ"
        }
    }

    var level: Int { self == .crab ? 1 : 0 }
}

/// 夜の動き。
enum Pace: String, CaseIterable, Identifiable {
    case lively, usual, slow
    var id: String { rawValue }

    var label: String {
        switch self {
        case .lively: "よく動く"
        case .usual: "ふつう"
        case .slow: "あまり動かない"
        }
    }

    var level: Int { self == .slow ? 1 : 0 }
}

/// 毛。
enum Fur: String, CaseIterable, Identifiable {
    case fine, thin, bitten
    var id: String { rawValue }

    var label: String {
        switch self {
        case .fine: "ふさふさ"
        case .thin: "薄いところ"
        case .bitten: "かじった跡"
        }
    }

    var level: Int {
        switch self {
        case .fine: 0
        case .thin: 1
        case .bitten: 2
        }
    }
}

// MARK: - 計算用

struct Mass: Equatable {
    var at: Date
    var g: Double
}

struct Dish: Equatable {
    var at: Date
    var fruit: Int
    var veggie: Int
    var protein: Int
    var nectar: Int
    var calcium: Bool
    var left: Leftover

    var total: Int { fruit + veggie + protein + nectar }
}

struct Temp: Equatable {
    var at: Date
    var c: Double
}

struct Evening: Equatable {
    var day: Date
    var voice: Voice?
    var pace: Pace?
    var fur: Fur?

    var level: Int { [voice?.level, pace?.level, fur?.level].compactMap { $0 }.max() ?? 0 }
}

struct Hug: Equatable {
    var at: Date
    var minutes: Int
}

enum When {
    static var cal: Calendar { Calendar.current }
    static func add(_ n: Int, _ d: Date) -> Date { cal.date(byAdding: .day, value: n, to: d)! }
    static func gap(_ a: Date, _ b: Date) -> Int {
        cal.dateComponents([.day], from: cal.startOfDay(for: a), to: cal.startOfDay(for: b)).day ?? 0
    }
    static func same(_ a: Date, _ b: Date) -> Bool { cal.isDate(a, inSameDayAs: b) }
    static func start(_ d: Date) -> Date { cal.startOfDay(for: d) }
}
