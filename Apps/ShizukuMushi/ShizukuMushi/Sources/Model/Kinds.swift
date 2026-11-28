import Foundation

/// 種類。温度・霧吹きの回数の目安がちがう。
enum Species: String, CaseIterable, Identifiable {
    case veiled, panther, jackson, other
    var id: String { rawValue }

    var label: String {
        switch self {
        case .veiled: "エボシカメレオン"
        case .panther: "パンサーカメレオン"
        case .jackson: "ジャクソンカメレオン"
        case .other: "そのほか"
        }
    }

    /// 1日の霧吹きの回数の目安。
    var mistsPerDay: Int {
        switch self {
        case .veiled: 2
        case .panther, .other: 3
        case .jackson: 4
        }
    }

    /// ホットスポット・ケージの中の温度（℃）。
    var basking: ClosedRange<Double> {
        switch self {
        case .veiled: 32...35
        case .panther, .other: 30...33
        case .jackson: 26...29
        }
    }

    var ambient: ClosedRange<Double> {
        switch self {
        case .veiled, .panther, .other: 24...29
        case .jackson: 20...25
        }
    }

    /// 夜の温度の目安（昼より下げる）。
    var night: ClosedRange<Double> {
        switch self {
        case .jackson: 13...18
        default: 18...23
        }
    }
}

enum Gender: String, CaseIterable, Identifiable {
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

enum MistMethod: String, CaseIterable, Identifiable {
    case spray, dripper, system
    var id: String { rawValue }

    var label: String {
        switch self {
        case .spray: "霧吹き"
        case .dripper: "ドリッパー"
        case .system: "ミストシステム"
        }
    }
}

enum Insect: String, CaseIterable, Identifiable {
    case cricket, dubia, silkworm, mealworm, hornworm, fly, other
    var id: String { rawValue }

    var label: String {
        switch self {
        case .cricket: "コオロギ"
        case .dubia: "デュビア"
        case .silkworm: "シルクワーム"
        case .mealworm: "ミルワーム"
        case .hornworm: "ホーンワーム"
        case .fly: "ハエ"
        case .other: "そのほか"
        }
    }
}

/// 虫にまぶすもの。
enum Dust: String, CaseIterable, Identifiable {
    case calcium, calciumD3, vitamin, none
    var id: String { rawValue }

    var label: String {
        switch self {
        case .calcium: "カルシウム（D3なし）"
        case .calciumD3: "カルシウム＋D3"
        case .vitamin: "マルチビタミン"
        case .none: "なし"
        }
    }

    var short: String {
        switch self {
        case .calcium: "Ca"
        case .calciumD3: "D3"
        case .vitamin: "ビタ"
        case .none: "—"
        }
    }
}

/// 尿酸（白いところ）の色。オレンジや黄色は水不足のサイン。
enum Urate: String, CaseIterable, Identifiable {
    case white, yellow, orange, none
    var id: String { rawValue }

    var label: String {
        switch self {
        case .white: "白"
        case .yellow: "うすい黄色"
        case .orange: "オレンジ"
        case .none: "出ていない"
        }
    }
}

enum EyeState: String, CaseIterable, Identifiable {
    case normal, sunken, closed
    var id: String { rawValue }

    var label: String {
        switch self {
        case .normal: "ふつう"
        case .sunken: "くぼんでいる"
        case .closed: "日中も閉じがち"
        }
    }
}

enum BodyTone: String, CaseIterable, Identifiable {
    case normal, dark, stress
    var id: String { rawValue }

    var label: String {
        switch self {
        case .normal: "ふだんの色"
        case .dark: "暗い色"
        case .stress: "ストレス柄"
        }
    }
}

// MARK: - 計算に使う値

struct MistMark: Equatable {
    var at: Date
    var sawDrinking: Bool
}

struct FeedMark: Equatable {
    var at: Date
    var dust: Dust
    var count: Int
}

struct CheckMark: Equatable {
    var day: Date
    var urate: Urate?
    var eye: EyeState?
    var tone: BodyTone?
}

struct WeightMark: Equatable {
    var at: Date
    var grams: Double
}

struct TempMark: Equatable {
    var at: Date
    var basking: Double?
    var ambient: Double?
    var night: Double?
}

enum Day {
    static var cal: Calendar { Calendar.current }
    static func shift(_ n: Int, _ d: Date) -> Date { cal.date(byAdding: .day, value: n, to: d)! }
    static func count(_ a: Date, _ b: Date) -> Int {
        cal.dateComponents([.day], from: cal.startOfDay(for: a), to: cal.startOfDay(for: b)).day ?? 0
    }
    static func same(_ a: Date, _ b: Date) -> Bool { cal.isDate(a, inSameDayAs: b) }
}
