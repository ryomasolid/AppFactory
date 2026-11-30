import Foundation

/// 品種（絵の色に使う）。
enum Line: String, CaseIterable, Identifiable {
    case bell, cranwell, chaco, albino, mint, other
    var id: String { rawValue }

    var label: String {
        switch self {
        case .bell: "ベルツノガエル"
        case .cranwell: "クランウェルツノガエル"
        case .chaco: "チャコガエル"
        case .albino: "アルビノ"
        case .mint: "ペパーミント"
        case .other: "そのほか"
        }
    }

    var short: String {
        switch self {
        case .bell: "ベル"
        case .cranwell: "クランウェル"
        case .chaco: "チャコ"
        case .albino: "アルビノ"
        case .mint: "ミント"
        case .other: "そのほか"
        }
    }
}

/// 床材。水だけの飼い方は汚れが早いので、水換えを毎日に。
enum Bedding: String, CaseIterable, Identifiable {
    case water, moss, soil, paper
    var id: String { rawValue }

    var label: String {
        switch self {
        case .water: "水だけ"
        case .moss: "水苔"
        case .soil: "ソイル"
        case .paper: "キッチンペーパー"
        }
    }

    /// 何日ごとに水をかえる・洗うか。
    var every: Int {
        switch self {
        case .water, .paper: 1
        case .moss: 3
        case .soil: 7
        }
    }
}

/// 体重で分けた育ちぐあい。ごはんの間隔が変わる。
enum Phase: String, CaseIterable {
    case baby, young, adult

    static func of(_ g: Double?) -> Phase {
        guard let g else { return .young }
        if g < 15 { return .baby }
        if g < 100 { return .young }
        return .adult
    }

    var label: String {
        switch self {
        case .baby: "ベビー"
        case .young: "ヤング"
        case .adult: "アダルト"
        }
    }

    var every: Int {
        switch self {
        case .baby: 2
        case .young: 4
        case .adult: 7
        }
    }

    var range: String {
        switch self {
        case .baby: "15g 未満"
        case .young: "15〜100g"
        case .adult: "100g 以上"
        }
    }
}

enum Prey: String, CaseIterable, Identifiable {
    case pellet, cricket, roach, mouse, worm, fish
    var id: String { rawValue }

    var label: String {
        switch self {
        case .pellet: "人工飼料"
        case .cricket: "コオロギ"
        case .roach: "デュビア"
        case .mouse: "ピンクマウス"
        case .worm: "ワーム"
        case .fish: "小赤（金魚）"
        }
    }
}

/// ごはんの結果。
enum End: String, CaseIterable, Identifiable {
    case ate, refused, vomit
    var id: String { rawValue }

    var label: String {
        switch self {
        case .ate: "食べた"
        case .refused: "食べない"
        case .vomit: "吐き戻した"
        }
    }
}

// MARK: - 計算用

struct Gram: Equatable {
    var at: Date
    var g: Double
}

struct Bite: Equatable {
    var at: Date
    var prey: Prey
    var end: End
}

struct Heat: Equatable {
    var at: Date
    var c: Double
}

struct Doze: Equatable {
    var from: Date
    var to: Date?
}

enum Cal {
    static var cal: Calendar { Calendar.current }
    static func move(_ n: Int, _ d: Date) -> Date { cal.date(byAdding: .day, value: n, to: d)! }
    static func diff(_ a: Date, _ b: Date) -> Int {
        cal.dateComponents([.day], from: cal.startOfDay(for: a), to: cal.startOfDay(for: b)).day ?? 0
    }
    static func same(_ a: Date, _ b: Date) -> Bool { cal.isDate(a, inSameDayAs: b) }
    static func dawn(_ d: Date) -> Date { cal.startOfDay(for: d) }
}
