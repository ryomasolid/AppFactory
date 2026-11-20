import Foundation

enum CatSex: String, CaseIterable, Identifiable, Codable {
    case male, female

    var id: String { rawValue }
    var label: String { self == .male ? "オス" : "メス" }
}

/// ふだんのごはん。ウェットが多いほど、水を飲む量は少なくなる。
enum Diet: String, CaseIterable, Identifiable, Codable {
    case dry, mixed, wet

    var id: String { rawValue }

    var label: String {
        switch self {
        case .dry: "ドライ中心"
        case .mixed: "ドライとウェット"
        case .wet: "ウェット中心"
        }
    }

    /// 飲みすぎの目安（体重1kgあたり1日 ml）。
    var thirstLimit: Double {
        switch self {
        case .dry: 60
        case .mixed: 50
        case .wet: 40
        }
    }
}

/// トイレ1回の中身。
enum Deposit: String, CaseIterable, Identifiable, Codable {
    case peeSmall, peeMedium, peeLarge
    case poopHard, poopNormal, poopSoft, poopRunny

    var id: String { rawValue }

    var isPee: Bool { [.peeSmall, .peeMedium, .peeLarge].contains(self) }

    var label: String {
        switch self {
        case .peeSmall: "小（ピンポン玉より小さい）"
        case .peeMedium: "中（ピンポン玉〜ゴルフボール）"
        case .peeLarge: "大（にぎりこぶしくらい）"
        case .poopHard: "かたい・コロコロ"
        case .poopNormal: "ふつう"
        case .poopSoft: "やわらかい"
        case .poopRunny: "下痢"
        }
    }

    var short: String {
        switch self {
        case .peeSmall: "小"
        case .peeMedium: "中"
        case .peeLarge: "大"
        case .poopHard: "かたい"
        case .poopNormal: "ふつう"
        case .poopSoft: "やわらかい"
        case .poopRunny: "下痢"
        }
    }

    /// おしっこの量の点数（小1・中2・大3）。
    var volume: Int {
        switch self {
        case .peeSmall: 1
        case .peeMedium: 2
        case .peeLarge: 3
        default: 0
        }
    }
}

/// 吐いたものの種類。
enum Vomit: String, CaseIterable, Identifiable, Codable {
    case hairball, food, foam, yellow, blood

    var id: String { rawValue }

    var label: String {
        switch self {
        case .hairball: "毛玉"
        case .food: "ごはん"
        case .foam: "白い泡・液体"
        case .yellow: "黄色い液体"
        case .blood: "血がまじる"
        }
    }
}
