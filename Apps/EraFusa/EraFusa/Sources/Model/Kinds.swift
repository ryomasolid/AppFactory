import Foundation

/// 色の種類（絵の色に使う）。
enum Morph: String, CaseIterable, Identifiable {
    case leucistic, marble, gold, albino, black, other
    var id: String { rawValue }

    var label: String {
        switch self {
        case .leucistic: "リューシ"
        case .marble: "マーブル"
        case .gold: "ゴールド"
        case .albino: "アルビノ"
        case .black: "ブラック"
        case .other: "そのほか"
        }
    }
}

/// 水槽の底。砂利は飲みこむと腸につまることがある。
enum Floor: String, CaseIterable, Identifiable {
    case bare, sand, gravel
    var id: String { rawValue }

    var label: String {
        switch self {
        case .bare: "底砂なし"
        case .sand: "細かい砂"
        case .gravel: "砂利"
        }
    }
}

/// 全長で分けた育ちぐあい。ごはんの間隔が変わる。
enum Stage: String, CaseIterable {
    case baby, young, adult

    static func of(_ cm: Double) -> Stage {
        if cm < 10 { return .baby }
        if cm < 18 { return .young }
        return .adult
    }

    var label: String {
        switch self {
        case .baby: "ちび"
        case .young: "わかもの"
        case .adult: "おとな"
        }
    }

    /// 何日に1回ごはんをあげるか。
    var every: Int {
        switch self {
        case .baby: 1
        case .young: 2
        case .adult: 3
        }
    }

    var range: String {
        switch self {
        case .baby: "10cm未満"
        case .young: "10〜18cm"
        case .adult: "18cm以上"
        }
    }
}

enum Food: String, CaseIterable, Identifiable {
    case pellet, bloodworm, earthworm, shrimp, fish
    var id: String { rawValue }

    var label: String {
        switch self {
        case .pellet: "人工飼料"
        case .bloodworm: "冷凍アカムシ"
        case .earthworm: "ミミズ"
        case .shrimp: "クリル・エビ"
        case .fish: "メダカなど生き餌"
        }
    }

    var short: String {
        switch self {
        case .pellet: "飼料"
        case .bloodworm: "アカムシ"
        case .earthworm: "ミミズ"
        case .shrimp: "エビ"
        case .fish: "生き餌"
        }
    }
}

/// 水換えでかえた割合。
enum Share: String, CaseIterable, Identifiable {
    case quarter, third, half, whole
    var id: String { rawValue }

    var label: String {
        switch self {
        case .quarter: "1/4"
        case .third: "1/3"
        case .half: "半分"
        case .whole: "全部"
        }
    }
}

/// エラ（外にふさふさ出ている3対）。
enum Gill: String, CaseIterable, Identifiable {
    case fluffy, thin, curled, fuzz
    var id: String { rawValue }

    var label: String {
        switch self {
        case .fluffy: "ふさふさ"
        case .thin: "細く縮んだ"
        case .curled: "前に曲がる"
        case .fuzz: "白いわた"
        }
    }

    var level: Int {
        switch self {
        case .fluffy: 0
        case .thin, .curled: 1
        case .fuzz: 2
        }
    }
}

/// 皮ふ・からだ。
enum Hide: String, CaseIterable, Identifiable {
    case smooth, haze, red, floating, scratch
    var id: String { rawValue }

    var label: String {
        switch self {
        case .smooth: "つるつる"
        case .haze: "白いもや"
        case .red: "赤みがある"
        case .floating: "おしりが浮く"
        case .scratch: "傷・指が欠けた"
        }
    }

    var level: Int {
        switch self {
        case .smooth: 0
        case .floating, .scratch: 1
        case .haze, .red: 2
        }
    }
}

/// ようす。
enum Move: String, CaseIterable, Identifiable {
    case calm, gulping, restless, still
    var id: String { rawValue }

    var label: String {
        switch self {
        case .calm: "のんびり"
        case .gulping: "よく水面へ"
        case .restless: "せわしない"
        case .still: "ぐったり"
        }
    }

    var level: Int {
        switch self {
        case .calm: 0
        case .gulping, .restless: 1
        case .still: 2
        }
    }
}

// MARK: - 計算用の写し

struct TempPoint: Equatable {
    var at: Date
    var celsius: Double
}

struct FeedPoint: Equatable {
    var at: Date
    var food: Food
    var ate: Bool
}

struct RefillPoint: Equatable {
    var at: Date
    var share: Share
}

struct CheckPoint: Equatable {
    var day: Date
    var gill: Gill?
    var hide: Hide?
    var move: Move?

    var level: Int { [gill?.level, hide?.level, move?.level].compactMap { $0 }.max() ?? 0 }
}

struct LengthPoint: Equatable {
    var at: Date
    var cm: Double
}

enum Day {
    static var cal: Calendar { Calendar.current }
    static func shift(_ n: Int, _ d: Date) -> Date { cal.date(byAdding: .day, value: n, to: d)! }
    static func between(_ a: Date, _ b: Date) -> Int {
        cal.dateComponents([.day], from: cal.startOfDay(for: a), to: cal.startOfDay(for: b)).day ?? 0
    }
    static func same(_ a: Date, _ b: Date) -> Bool { cal.isDate(a, inSameDayAs: b) }
    static func top(_ d: Date) -> Date { cal.startOfDay(for: d) }
}
