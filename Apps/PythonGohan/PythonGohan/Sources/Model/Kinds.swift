import Foundation

enum SnakeSex: String, CaseIterable, Identifiable {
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

/// 餌の種類。
enum Prey: String, CaseIterable, Identifiable {
    case mouse, rat, chick, other
    var id: String { rawValue }
    var label: String {
        switch self {
        case .mouse: "マウス"
        case .rat: "ラット"
        case .chick: "ヒヨコ"
        case .other: "その他"
        }
    }
}

/// 餌の大きさの呼び名。
enum PreyStage: String, CaseIterable, Identifiable {
    case pinky, fuzzy, hopper, adult, jumbo
    var id: String { rawValue }
    var label: String {
        switch self {
        case .pinky: "ピンク"
        case .fuzzy: "ファジー"
        case .hopper: "ホッパー"
        case .adult: "アダルト"
        case .jumbo: "ジャンボ"
        }
    }
}

/// あげてみてどうだったか。
enum Outcome: String, CaseIterable, Identifiable {
    case ate, refused, regurgitated
    var id: String { rawValue }
    var label: String {
        switch self {
        case .ate: "食べた"
        case .refused: "食べなかった"
        case .regurgitated: "吐き戻した"
        }
    }
    var symbol: String {
        switch self {
        case .ate: "checkmark.circle.fill"
        case .refused: "xmark.circle"
        case .regurgitated: "arrow.uturn.backward.circle.fill"
        }
    }
}

/// 脱皮した皮のむけ方。
enum ShedQuality: String, CaseIterable, Identifiable {
    case whole, pieces, eyecaps
    var id: String { rawValue }
    var label: String {
        switch self {
        case .whole: "1枚できれいに"
        case .pieces: "ちぎれた"
        case .eyecaps: "目に皮が残った"
        }
    }
    var short: String {
        switch self {
        case .whole: "きれい"
        case .pieces: "ちぎれ"
        case .eyecaps: "目に残り"
        }
    }
}

// 判定に使う値だけを抜き出したもの（SwiftData と切りはなしてテストする）。

struct FeedTry: Equatable {
    let on: Date
    let outcome: Outcome
    var grams: Double?
}

struct MassPoint: Equatable {
    let on: Date
    let g: Double
}

struct ShedSpan: Equatable {
    var blueOn: Date?
    var shedOn: Date?
    var quality: ShedQuality?

    /// 並べるときの日付（目が青くなった日、なければ脱皮の日）。
    var start: Date { blueOn ?? shedOn ?? .distantPast }
}

struct AirReading: Equatable {
    let at: Date
    let hot: Double
    let cool: Double
    var humidity: Double?
}
