import Foundation

/// クワガタかカブトムシか。
enum Family: String, Codable {
    case stag, rhino

    var label: String { self == .stag ? "クワガタ" : "カブトムシ" }
}

/// 幼虫のエサ（ビンの中身）。
enum Medium: String, CaseIterable, Identifiable, Codable {
    case fungus, mat, wood

    var id: String { rawValue }

    var label: String {
        switch self {
        case .fungus: "菌糸ビン"
        case .mat: "マット"
        case .wood: "材（産卵木）"
        }
    }
}

/// 種類。幼虫の期間・蛹の日数・羽化から後食までの日数・温度の目安を持つ。
enum Species: String, CaseIterable, Identifiable, Codable {
    case ookuwa, hirata, nokogiri, miyama, kokuwa, nijiiro, giraffa
    case kabuto, hercules, caucasus, atlas
    case otherStag, otherRhino

    var id: String { rawValue }

    var label: String {
        switch self {
        case .ookuwa: "オオクワガタ"
        case .hirata: "ヒラタクワガタ"
        case .nokogiri: "ノコギリクワガタ"
        case .miyama: "ミヤマクワガタ"
        case .kokuwa: "コクワガタ"
        case .nijiiro: "ニジイロクワガタ"
        case .giraffa: "ギラファノコギリクワガタ"
        case .kabuto: "カブトムシ（国産）"
        case .hercules: "ヘラクレスオオカブト"
        case .caucasus: "コーカサスオオカブト"
        case .atlas: "アトラスオオカブト"
        case .otherStag: "そのほかのクワガタ"
        case .otherRhino: "そのほかのカブトムシ"
        }
    }

    /// 個体番号の頭につける2文字。
    var tag: String {
        switch self {
        case .ookuwa: "OK"
        case .hirata: "HR"
        case .nokogiri: "NK"
        case .miyama: "MY"
        case .kokuwa: "KK"
        case .nijiiro: "NJ"
        case .giraffa: "GR"
        case .kabuto: "KB"
        case .hercules: "HH"
        case .caucasus: "CC"
        case .atlas: "AT"
        case .otherStag: "SX"
        case .otherRhino: "RX"
        }
    }

    var family: Family {
        switch self {
        case .kabuto, .hercules, .caucasus, .atlas, .otherRhino: .rhino
        default: .stag
        }
    }

    /// 大型の外国産カブト（3齢のマットの減りが早い）。
    var bigRhino: Bool { [.hercules, .caucasus, .atlas].contains(self) }

    /// ふ化から蛹になるまでの、ふつうの月数。
    var larvaMonths: Int {
        switch self {
        case .ookuwa: 10
        case .hirata: 8
        case .nokogiri: 12
        case .miyama: 16
        case .kokuwa: 8
        case .nijiiro: 6
        case .giraffa: 10
        case .kabuto: 9
        case .hercules: 20
        case .caucasus: 12
        case .atlas: 8
        case .otherStag: 10
        case .otherRhino: 12
        }
    }

    /// 蛹から羽化までの日数の目安。
    var pupaDays: Int {
        switch self {
        case .nijiiro, .kokuwa, .kabuto: 25
        case .miyama, .giraffa, .caucasus: 35
        case .hercules: 40
        default: 30
        }
    }

    /// 羽化してからエサを食べはじめる（後食）までの日数の目安。
    var feedDays: Int {
        switch self {
        case .kabuto: 10
        case .nijiiro: 30
        case .hirata, .atlas, .otherRhino: 45
        case .ookuwa, .kokuwa, .giraffa, .caucasus, .otherStag: 60
        case .hercules: 75
        case .nokogiri, .miyama: 150
        }
    }

    /// 幼虫を育てる温度の目安（℃）。
    var comfort: ClosedRange<Double> {
        switch self {
        case .miyama: 16...21
        case .nokogiri: 18...24
        case .hercules: 19...23
        case .caucasus: 20...24
        case .nijiiro, .giraffa, .atlas: 22...26
        case .hirata, .kabuto: 20...26
        default: 20...25
        }
    }

    /// 最初に選ぶエサ。
    var usualMedium: Medium {
        switch self {
        case .nokogiri, .miyama: .mat
        default: family == .stag ? .fungus : .mat
        }
    }
}

/// 育ちぐあい。
enum Stage: String, CaseIterable, Identifiable, Codable {
    case egg, l1, l2, l3, prepupa, pupa, adult, gone

    var id: String { rawValue }

    var label: String {
        switch self {
        case .egg: "卵"
        case .l1: "1齢"
        case .l2: "2齢"
        case .l3: "3齢"
        case .prepupa: "前蛹"
        case .pupa: "蛹"
        case .adult: "成虫"
        case .gone: "飼育おわり"
        }
    }

    /// エサのビンを替える時期か。
    var isFeedingLarva: Bool { self == .l1 || self == .l2 || self == .l3 }

    /// 動かしたりビンを替えたりしてはいけない時期。
    var keepStill: Bool { self == .prepupa || self == .pupa }

    var next: Stage? {
        switch self {
        case .egg: .l1
        case .l1: .l2
        case .l2: .l3
        case .l3: .prepupa
        case .prepupa: .pupa
        case .pupa: .adult
        case .adult: .gone
        case .gone: nil
        }
    }
}

enum Gender: String, CaseIterable, Identifiable, Codable {
    case male, female, unknown

    var id: String { rawValue }

    var label: String {
        switch self {
        case .male: "♂"
        case .female: "♀"
        case .unknown: "不明"
        }
    }
}
