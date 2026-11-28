import Foundation

/// 品種。長いヒレの品種は、ヒレの傷みと水流に気をつける。
enum Strain: String, CaseIterable, Identifiable {
    case halfmoon, plakat, crowntail, doubletail, veiltail, other
    var id: String { rawValue }

    var label: String {
        switch self {
        case .halfmoon: "ハーフムーン"
        case .plakat: "プラカット"
        case .crowntail: "クラウンテール"
        case .doubletail: "ダブルテール"
        case .veiltail: "トラディショナル"
        case .other: "そのほか"
        }
    }

    var longFin: Bool { self != .plakat }
}

enum Sex: String, CaseIterable, Identifiable {
    case male, female, unknown
    var id: String { rawValue }

    var label: String {
        switch self {
        case .male: "オス"
        case .female: "メス"
        case .unknown: "わからない"
        }
    }
}

/// ごはんの種類。絶食日も1件として残す。
enum Food: String, CaseIterable, Identifiable {
    case pellet, bloodworm, brine, flake, fast
    var id: String { rawValue }

    var label: String {
        switch self {
        case .pellet: "ペレット"
        case .bloodworm: "冷凍アカムシ"
        case .brine: "ブラインシュリンプ"
        case .flake: "フレーク"
        case .fast: "絶食日"
        }
    }

    var short: String {
        switch self {
        case .pellet: "粒"
        case .bloodworm: "アカムシ"
        case .brine: "ブライン"
        case .flake: "フレーク"
        case .fast: "絶食"
        }
    }

    /// 数えるときの単位。
    var unit: String {
        switch self {
        case .pellet: "粒"
        case .bloodworm: "匹"
        case .brine, .flake: "つまみ"
        case .fast: ""
        }
    }

    static var feeds: [Food] { allCases.filter { $0 != .fast } }
}

/// 水換えでかえた量。
enum Portion: String, CaseIterable, Identifiable {
    case all, half, third, quarter
    var id: String { rawValue }

    var label: String {
        switch self {
        case .all: "全部"
        case .half: "半分"
        case .third: "1/3"
        case .quarter: "1/4"
        }
    }

    var fraction: Double {
        switch self {
        case .all: 1
        case .half: 0.5
        case .third: 1.0 / 3
        case .quarter: 0.25
        }
    }
}

/// ヒレのようす。
enum Fin: String, CaseIterable, Identifiable {
    case fine, clamped, frayed, melting, bitten
    var id: String { rawValue }

    var label: String {
        switch self {
        case .fine: "ひらひら"
        case .clamped: "たたんでいる"
        case .frayed: "ふちが白い"
        case .melting: "とけて短い"
        case .bitten: "かじった跡"
        }
    }
}

/// からだのようす。
enum Skin: String, CaseIterable, Identifiable {
    case clear, spots, pinecone, bloated, pale
    var id: String { rawValue }

    var label: String {
        switch self {
        case .clear: "ふつう"
        case .spots: "白い点"
        case .pinecone: "うろこが立つ"
        case .bloated: "おなかがはる"
        case .pale: "色があせた"
        }
    }
}

/// 泳ぎかた。
enum Swim: String, CaseIterable, Identifiable {
    case lively, bottom, gasping
    var id: String { rawValue }

    var label: String {
        switch self {
        case .lively: "元気に泳ぐ"
        case .bottom: "底でじっと"
        case .gasping: "水面でぱくぱく"
        }
    }
}

// MARK: - 計算に使う値（モデルから写す）

struct ChangeNote: Equatable {
    var at: Date
    var portion: Portion
    var conditioner: Bool
}

struct HeatNote: Equatable {
    var at: Date
    var celsius: Double
}

struct MealNote: Equatable {
    var at: Date
    var food: Food
    var pieces: Int
    var leftover: Bool
}

struct LookNote: Equatable {
    var day: Date
    var fin: Fin?
    var skin: Skin?
    var swim: Swim?
}

struct FlareNote: Equatable {
    var at: Date
    var minutes: Int
}

enum Cal {
    static var cal: Calendar { Calendar.current }
    static func add(_ n: Int, _ d: Date) -> Date { cal.date(byAdding: .day, value: n, to: d)! }
    static func gap(_ a: Date, _ b: Date) -> Int {
        cal.dateComponents([.day], from: cal.startOfDay(for: a), to: cal.startOfDay(for: b)).day ?? 0
    }
    static func sameDay(_ a: Date, _ b: Date) -> Bool { cal.isDate(a, inSameDayAs: b) }
    static func start(_ d: Date) -> Date { cal.startOfDay(for: d) }
}
