import Foundation

/// うさぎの品種。おとなの体重の目安と、毛の長さ（ブラッシングの回数に効く）を持つ。
enum Breed: String, CaseIterable, Identifiable, Codable {
    case netherlandDwarf, hollandLop, miniRex, lionhead, americanFuzzyLop, dwarfHotot, jerseyWooly, miniLop, mixed, flemishGiant, other

    var id: String { rawValue }

    var label: String {
        switch self {
        case .netherlandDwarf: "ネザーランドドワーフ"
        case .hollandLop: "ホーランドロップ"
        case .miniRex: "ミニレッキス"
        case .lionhead: "ライオンヘッド"
        case .americanFuzzyLop: "アメリカンファジーロップ"
        case .dwarfHotot: "ドワーフホト"
        case .jerseyWooly: "ジャージーウーリー"
        case .miniLop: "ミニロップ"
        case .mixed: "ミックス（ミニウサギ）"
        case .flemishGiant: "フレミッシュジャイアント"
        case .other: "そのほか"
        }
    }

    /// おとなの体重の目安（g）。
    var adultGrams: ClosedRange<Double> {
        switch self {
        case .netherlandDwarf: 800...1200
        case .hollandLop: 1300...1800
        case .miniRex: 1400...2000
        case .lionhead: 1100...1700
        case .americanFuzzyLop: 1300...1800
        case .dwarfHotot: 900...1400
        case .jerseyWooly: 1000...1500
        case .miniLop: 2000...3000
        case .mixed: 1500...2500
        case .flemishGiant: 6000...9000
        case .other: 1000...3000
        }
    }

    /// 毛が長く、毛玉と毛球症に気をつけたい品種。
    var longCoat: Bool {
        switch self {
        case .lionhead, .americanFuzzyLop, .jerseyWooly: true
        default: false
        }
    }
}

enum Sex: String, CaseIterable, Identifiable, Codable {
    case buck, doe, unknown

    var id: String { rawValue }

    var label: String {
        switch self {
        case .buck: "オス"
        case .doe: "メス"
        case .unknown: "わからない"
        }
    }
}
