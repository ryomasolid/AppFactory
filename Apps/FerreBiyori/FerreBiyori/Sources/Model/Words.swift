import Foundation

/// 記録で選ぶことば。`level` は 0=ふつう 1=気になる 2=急ぎ。
protocol Pickable: RawRepresentable, CaseIterable, Hashable, Identifiable where RawValue == String {
    var label: String { get }
    var level: Int { get }
}

extension Pickable { var id: String { rawValue } }

enum Meal: String, Pickable {
    case plenty, less, nothing
    var label: String { ["よく食べた", "少なめ", "食べない"][level] }
    var level: Int { self == .plenty ? 0 : self == .less ? 1 : 2 }
}

enum Poop: String, Pickable {
    case good, soft, slimy, black, absent
    var label: String {
        switch self {
        case .good: "ふつう"
        case .soft: "やわらかい"
        case .slimy: "緑・ねばねば"
        case .black: "黒い"
        case .absent: "出ない"
        }
    }
    var level: Int { self == .good ? 0 : (self == .black || self == .absent) ? 2 : 1 }
}

enum Pee: String, Pickable {
    case good, strain
    var label: String { self == .good ? "ふつう" : "出にくい" }
    var level: Int { self == .good ? 0 : 2 }
}

enum Energy: String, Pickable {
    case lively, sleepy, limp
    var label: String { ["元気", "寝てばかり", "ぐったり"][level] }
    var level: Int { self == .lively ? 0 : self == .sleepy ? 1 : 2 }
}

enum WobbleSign: String, Pickable {
    case stagger, hindLegs, stare, drool, seizure
    var label: String {
        switch self {
        case .stagger: "ふらふら歩く"
        case .hindLegs: "後ろ足に力が入らない"
        case .stare: "ぼーっとする"
        case .drool: "よだれ・口をかく"
        case .seizure: "けいれん・意識がない"
        }
    }
    var level: Int { self == .seizure ? 2 : 1 }
}

enum Coat: String, CaseIterable, Identifiable {
    case sable, silver, cinnamon, butter, albino, panda
    var id: String { rawValue }
    var label: String {
        switch self {
        case .sable: "セーブル"
        case .silver: "シルバー"
        case .cinnamon: "シナモン"
        case .butter: "バタースコッチ"
        case .albino: "アルビノ"
        case .panda: "パンダ"
        }
    }
}

/// 毛の地図：からだの6か所 ×（0 ふさふさ・1 うすい・2 はげている）。
struct FurMap: Equatable {
    enum Spot: String, CaseIterable, Identifiable {
        case tail, rump, back, side, belly, neck
        var id: String { rawValue }
        var label: String {
            switch self {
            case .tail: "しっぽ"
            case .rump: "腰"
            case .back: "背中"
            case .side: "わき腹"
            case .belly: "おなか"
            case .neck: "首・肩"
            }
        }
    }

    private(set) var levels: [Spot: Int] = [:]

    init() {}

    init(text: String) {
        for part in text.split(separator: ",") {
            let pair = part.split(separator: ":")
            if pair.count == 2, let s = Spot(rawValue: String(pair[0])), let n = Int(pair[1]), (1...2).contains(n) { levels[s] = n }
        }
    }

    subscript(_ s: Spot) -> Int {
        get { levels[s] ?? 0 }
        set { levels[s] = newValue > 0 ? min(newValue, 2) : nil }
    }

    /// 広がりの大きさ（うすい=1・はげ=2 の合計）。
    var extent: Int { levels.values.reduce(0, +) }
    var text: String { Spot.allCases.filter { self[$0] > 0 }.map { "\($0.rawValue):\(self[$0])" }.joined(separator: ",") }
    static let words = ["ふさふさ", "うすい", "はげている"]
    var summary: String {
        extent == 0 ? "異常なし" : Spot.allCases.filter { self[$0] > 0 }.map { "\($0.label) \(Self.words[self[$0]])" }.joined(separator: "・")
    }
}

extension Date {
    var midnight: Date { Calendar.current.startOfDay(for: self) }
    func adding(days: Int) -> Date { Calendar.current.date(byAdding: .day, value: days, to: self)! }
    /// 日付だけで数えた日数。
    func dayCount(to other: Date) -> Int { Calendar.current.dateComponents([.day], from: midnight, to: other.midnight).day ?? 0 }
    var short: String { formatted(.dateTime.month(.defaultDigits).day().weekday(.abbreviated).locale(Locale(identifier: "ja_JP"))) }
    var long: String { formatted(.dateTime.year().month(.defaultDigits).day().weekday(.abbreviated).locale(Locale(identifier: "ja_JP"))) }
}

enum Phrase {
    static func grams(_ v: Double) -> String { v.formatted(.number.precision(.fractionLength(0...1)).grouping(.never)) + "g" }
    static func percent(_ v: Double) -> String { "\(Int(abs(v).rounded()))%" }

    static func minutes(_ m: Int) -> String {
        m < 60 ? "\(m)分" : m % 60 == 0 ? "\(m / 60)時間" : "\(m / 60)時間\(m % 60)分"
    }

    /// 全角の数字やコンマも読む。
    static func number(_ s: String) -> Double? {
        let half = (s.applyingTransform(.fullwidthToHalfwidth, reverse: false) ?? s).replacingOccurrences(of: ",", with: ".")
        return Double(half.trimmingCharacters(in: .whitespaces))
    }

    static func age(from birth: Date, to now: Date = Date()) -> String {
        let c = Calendar.current.dateComponents([.year, .month], from: birth.midnight, to: now.midnight)
        let y = max(0, c.year ?? 0), m = max(0, c.month ?? 0)
        return y == 0 ? "\(m)か月" : m == 0 ? "\(y)歳" : "\(y)歳\(m)か月"
    }
}
