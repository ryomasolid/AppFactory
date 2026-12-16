import Foundation

/// 品種。
enum Breed: String, CaseIterable, Identifiable {
    case english, abyssinian, peruvian, teddy, crested, skinny, other
    var id: String { rawValue }

    var label: String {
        switch self {
        case .english: "イングリッシュ（短毛）"
        case .abyssinian: "アビシニアン"
        case .peruvian: "ペルビアン（長毛）"
        case .teddy: "テディ"
        case .crested: "クレステッド"
        case .skinny: "スキニー"
        case .other: "そのほか・ミックス"
        }
    }

    var short: String {
        switch self {
        case .english: "イングリッシュ"
        case .peruvian: "ペルビアン"
        case .other: "ミックス"
        default: label
        }
    }
}

/// 毛の色（絵の色に使う）。
enum Paint: String, CaseIterable, Identifiable {
    case brownWhite, tricolor, blackWhite, golden, white, other
    var id: String { rawValue }

    var label: String {
        switch self {
        case .brownWhite: "茶白"
        case .tricolor: "三毛"
        case .blackWhite: "黒白"
        case .golden: "ゴールデン"
        case .white: "白"
        case .other: "そのほか"
        }
    }
}

enum CavySex: String, CaseIterable, Identifiable {
    case boar, sow, unknown
    var id: String { rawValue }

    var label: String {
        switch self {
        case .boar: "オス"
        case .sow: "メス"
        case .unknown: "不明"
        }
    }
}

/// ビタミンCのもと。
enum Source: String, CaseIterable, Identifiable {
    case veggie, pellet, tablet
    var id: String { rawValue }

    var label: String {
        switch self {
        case .veggie: "野菜・果物"
        case .pellet: "ペレット"
        case .tablet: "サプリ"
        }
    }
}

/// ビタミンCの多い野菜・果物。mg は 100g あたり（日本食品標準成分表・生）。
enum Food: String, CaseIterable, Identifiable {
    case redPepper, yellowPepper, greenPepper, broccoli, parsley, kale, mizuna, daikonLeaf, cabbage, komatsuna, chingensai, kiwi, strawberry
    var id: String { rawValue }

    var label: String {
        switch self {
        case .redPepper: "赤ピーマン"
        case .yellowPepper: "黄ピーマン"
        case .greenPepper: "ピーマン"
        case .broccoli: "ブロッコリー"
        case .parsley: "パセリ"
        case .kale: "ケール"
        case .mizuna: "水菜"
        case .daikonLeaf: "大根の葉"
        case .cabbage: "キャベツ"
        case .komatsuna: "小松菜"
        case .chingensai: "チンゲンサイ"
        case .kiwi: "キウイ"
        case .strawberry: "いちご"
        }
    }

    var per100g: Double {
        switch self {
        case .redPepper: 170
        case .yellowPepper: 150
        case .greenPepper: 76
        case .broccoli: 140
        case .parsley: 120
        case .kale: 81
        case .mizuna: 55
        case .daikonLeaf: 53
        case .cabbage: 41
        case .komatsuna: 39
        case .chingensai: 24
        case .kiwi: 71
        case .strawberry: 62
        }
    }

    /// 果物は糖分が多いので、ときどきのおやつに。
    var sweet: Bool { self == .kiwi || self == .strawberry }

    func mg(_ grams: Double) -> Double { per100g * grams / 100 }
}

/// 牧草の減り。
enum Hay: String, CaseIterable, Identifiable {
    case plenty, usual, little, none
    var id: String { rawValue }

    var label: String {
        switch self {
        case .plenty: "もりもり"
        case .usual: "ふつう"
        case .little: "少なめ"
        case .none: "食べない"
        }
    }

    var weight: Int {
        switch self {
        case .plenty, .usual: 0
        case .little: 1
        case .none: 2
        }
    }
}

/// 食べ方（歯のサイン）。
enum Mouth: String, CaseIterable, Identifiable {
    case fine, spill, drool
    var id: String { rawValue }

    var label: String {
        switch self {
        case .fine: "ふつう"
        case .spill: "こぼす"
        case .drool: "よだれ"
        }
    }

    var weight: Int {
        switch self {
        case .fine: 0
        case .spill: 1
        case .drool: 2
        }
    }
}

/// 毛と皮膚。
enum Skin: String, CaseIterable, Identifiable {
    case fine, itchy, bald
    var id: String { rawValue }

    var label: String {
        switch self {
        case .fine: "つやつや"
        case .itchy: "かゆがる"
        case .bald: "毛が抜ける"
        }
    }

    var weight: Int { self == .fine ? 0 : 1 }
}

/// 歩き方。
enum Gait: String, CaseIterable, Identifiable {
    case brisk, still, sore
    var id: String { rawValue }

    var label: String {
        switch self {
        case .brisk: "元気"
        case .still: "じっとしている"
        case .sore: "足をかばう"
        }
    }

    var weight: Int {
        switch self {
        case .brisk: 0
        case .still: 1
        case .sore: 2
        }
    }
}

// MARK: - 計算に使う値

struct Gram: Equatable {
    var at: Date
    var value: Double
}

struct Dose: Equatable {
    var at: Date
    var source: Source
    var food: Food?
    var mg: Double
}

struct Air: Equatable {
    var at: Date
    var temp: Double
    var humidity: Double?
}

struct Look: Equatable {
    var day: Date
    var hay: Hay?
    var mouth: Mouth?
    var skin: Skin?
    var gait: Gait?

    var worst: Int { [hay?.weight, mouth?.weight, skin?.weight, gait?.weight].compactMap { $0 }.max() ?? 0 }
}

enum Day {
    static var cal: Calendar { Calendar.current }
    static func shift(_ n: Int, _ d: Date) -> Date { cal.date(byAdding: .day, value: n, to: d)! }
    static func between(_ a: Date, _ b: Date) -> Int {
        cal.dateComponents([.day], from: cal.startOfDay(for: a), to: cal.startOfDay(for: b)).day ?? 0
    }
    static func same(_ a: Date, _ b: Date) -> Bool { cal.isDate(a, inSameDayAs: b) }
    static func top(_ d: Date) -> Date { cal.startOfDay(for: d) }
    /// きょうを最後にした n 日ぶんの日付（古い順）。
    static func last(_ n: Int, _ now: Date) -> [Date] { (0..<n).reversed().map { shift(-$0, top(now)) } }
}
