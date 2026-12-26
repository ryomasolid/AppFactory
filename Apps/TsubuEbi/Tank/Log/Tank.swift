import Foundation

enum Breed: String, Codable, CaseIterable, Identifiable {
    case redBee, blackBee, golden, cherry, minami
    var id: String { rawValue }
    var title: String {
        switch self {
        case .redBee: "レッドビー"
        case .blackBee: "ブラックビー"
        case .golden: "ゴールデンビー"
        case .cherry: "チェリー"
        case .minami: "ミナミヌマエビ"
        }
    }
    var isBee: Bool { self == .redBee || self == .blackBee || self == .golden }
    /// はじめに入れておくめやす。水そうごとに書きかえられる。
    var bands: Bands {
        isBee ? Bands(temp: .init(20, 25), ph: .init(5.8, 6.8), gh: .init(4, 6), tds: .init(100, 180))
            : Bands(temp: .init(18, 27), ph: .init(6.5, 8), gh: .init(6, 12), tds: .init(150, 300))
    }
}

struct Band: Codable, Hashable {
    var lo, hi: Double
    init(_ lo: Double, _ hi: Double) { (self.lo, self.hi) = (min(lo, hi), max(lo, hi)) }
    /// -1 低い、0 めやすの中、1 高い
    func side(_ v: Double) -> Int { v < lo ? -1 : v > hi ? 1 : 0 }
}

struct Bands: Codable, Hashable { var temp, ph, gh, tds: Band }

enum Gauge: String, CaseIterable, Identifiable {
    case temp, ph, gh, tds
    var id: String { rawValue }
    var title: String { ["temp": "水温", "ph": "pH", "gh": "GH", "tds": "TDS"][rawValue]! }
    var unit: String { ["temp": "℃", "ph": "", "gh": "", "tds": "ppm"][rawValue]! }
    var band: KeyPath<Bands, Band> { switch self { case .temp: \.temp; case .ph: \.ph; case .gh: \.gh; case .tds: \.tds } }
    /// 入力まちがいとみなす範囲の外
    var sane: ClosedRange<Double> { switch self { case .temp: 0...45; case .ph: 3...11; case .gh: 0...40; case .tds: 0...3000 } }
}

/// 日誌の1行。できごとは足していくだけで、数はここから計算する。
struct Entry: Codable, Identifiable, Hashable {
    enum Kind: String, Codable, CaseIterable, Identifiable {
        case measure, change, census, loss, plant, note
        var id: String { rawValue }
        var title: String { ["measure": "水をはかった", "change": "水換え", "census": "数えた", "loss": "☆になった", "plant": "水草・もの", "note": "メモ"][rawValue]! }
        var icon: String { ["measure": "eyedropper.halffull", "change": "arrow.triangle.2.circlepath", "census": "number", "loss": "star.fill", "plant": "leaf.fill", "note": "pencil"][rawValue]! }
    }
    var id = UUID()
    var at: Date
    var kind: Kind
    /// 測った値。キーは Gauge の名前
    var values: [String: Double] = [:]
    /// 水換えは%、数えた・☆は匹数
    var amount = 0
    var text = ""
    var picture: String?
    func value(_ g: Gauge) -> Double? { values[g.rawValue] }
}

/// 抱卵した母エビ1匹。
struct Brood: Codable, Identifiable, Hashable {
    enum End: String, Codable { case hatched, dropped }
    var id = UUID()
    var name: String
    var found: Date
    /// 卵に黒い目が見えた日
    var eyes: Date?
    var end: End?
    var ended: Date?
    var babies = 0
    var days: Int? { ended.map { found.gap(to: $0) } }
}

struct Tank: Codable, Identifiable, Hashable {
    var id = UUID()
    var name: String
    var breed: Breed
    var made: Date
    var bands: Bands
    var entries: [Entry] = []
    var broods: [Brood] = []

    init(name: String, breed: Breed, made: Date = Date()) { (self.name, self.breed, self.made, bands) = (name, breed, made, breed.bands) }

    /// 新しい順
    var timeline: [Entry] { entries.sorted { $0.at > $1.at } }
    func latest(_ g: Gauge) -> (at: Date, value: Double)? { timeline.lazy.compactMap { e in e.value(g).map { (e.at, $0) } }.first }
    func series(_ g: Gauge) -> [(at: Date, value: Double)] { entries.sorted { $0.at < $1.at }.compactMap { e in e.value(g).map { (e.at, $0) } } }
    var carrying: [Brood] { broods.filter { $0.end == nil }.sorted { $0.found < $1.found } }

    /// さいごに数えた数 ＋ そのあと生まれた数 − ☆の数。一度も数えていなければ nil。
    var population: Int? {
        guard let c = timeline.first(where: { $0.kind == .census }) else { return nil }
        let born = broods.filter { $0.end == .hatched && ($0.ended ?? .distantPast) > c.at }.map(\.babies).reduce(0, +)
        let lost = entries.filter { $0.kind == .loss && $0.at > c.at }.map(\.amount).reduce(0, +)
        return max(0, c.amount + born - lost)
    }
}

extension Date {
    static let greg: Calendar = { var c = Calendar(identifier: .gregorian); c.locale = Locale(identifier: "ja_JP"); return c }()
    func gap(to d: Date) -> Int { let c = Date.greg; return c.dateComponents([.day], from: c.startOfDay(for: self), to: c.startOfDay(for: d)).day ?? 0 }
    func adding(_ days: Int) -> Date { Date.greg.date(byAdding: .day, value: days, to: self) ?? self }
    func ja(_ format: String) -> String { let f = DateFormatter(); f.calendar = Date.greg; f.locale = Date.greg.locale; f.dateFormat = format; return f.string(from: self) }
}

extension Double { var neat: String { let r = (self * 10).rounded() / 10; return r == r.rounded() ? String(Int(r)) : String(r) } }
