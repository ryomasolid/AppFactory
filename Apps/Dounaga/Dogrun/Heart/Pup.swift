import Foundation
import SwiftData

/// 毛色。絵の色もここから決まる。
enum Coat: String, CaseIterable, Codable, Identifiable {
    case red, blackTan, chocolate, cream, dapple
    var id: String { rawValue }
    var label: String {
        switch self {
        case .red: "レッド"
        case .blackTan: "ブラック＆タン"
        case .chocolate: "チョコ＆タン"
        case .cream: "クリーム"
        case .dapple: "ダップル"
        }
    }
}

/// その日の歩き方。数字が大きいほど急ぐ。
enum Gait: Int, CaseIterable, Codable, Identifiable {
    case fine, sore, wobbly, down
    var id: Int { rawValue }
    var label: String { ["いつもどおり", "痛そう", "ふらつく", "立てない"][rawValue] }
    var detail: String {
        ["元気に歩いている", "だっこや動きだしで鳴く・背中を丸める", "後ろ足がよろける・足先を引きずる", "後ろ足で立てない・体を支えられない"][rawValue]
    }
}

/// 腰や首のサイン。
enum Sign: String, CaseIterable, Codable, Identifiable {
    case yelp, refuse, hunch, scuff, neck, shiver, noPee
    var id: String { rawValue }
    var label: String {
        switch self {
        case .yelp: "さわるとキャンと鳴く"
        case .refuse: "段差をいやがる"
        case .hunch: "背中を丸める"
        case .scuff: "つめをこする音"
        case .neck: "首をすくめる"
        case .shiver: "ふるえる"
        case .noPee: "おしっこが出ない"
        }
    }
}

/// 日付は 20261227 の形の数で持つ。
enum Stamp {
    static let cal = Calendar(identifier: .gregorian)
    static func of(_ d: Date) -> Int {
        let c = cal.dateComponents([.year, .month, .day], from: d)
        return c.year! * 10000 + c.month! * 100 + c.day!
    }
    static func date(_ s: Int) -> Date { cal.date(from: DateComponents(year: s / 10000, month: s / 100 % 100, day: s % 100, hour: 12))! }
    static func move(_ s: Int, _ days: Int) -> Int { of(cal.date(byAdding: .day, value: days, to: date(s))!) }
    static func gap(_ a: Int, _ b: Int) -> Int { cal.dateComponents([.day], from: date(a), to: date(b)).day! }
    static var today: Int { of(.now) }
}

@Model final class Pup {
    @Attribute(.unique) var uid: UUID
    var name: String
    var coat: Coat
    var born: Date?
    /// 獣医さんと決めた理想の体重（kg）
    var ideal: Double?
    var order: Int
    @Attribute(.externalStorage) var face: Data?
    /// 家の見直しで、できているもの
    var home: [String]
    @Relationship(deleteRule: .cascade, inverse: \Page.pup) var pages: [Page]
    @Relationship(deleteRule: .cascade, inverse: \Rest.pup) var rests: [Rest]

    init(uid: UUID = UUID(), name: String, coat: Coat = .red, born: Date? = nil, ideal: Double? = nil, order: Int = 0) {
        (self.uid, self.name, self.coat, self.born, self.ideal, self.order) = (uid, name, coat, born, ideal, order)
        (face, home, pages, rests) = (nil, [], [], [])
    }

    func page(_ s: Int) -> Page? { pages.first { $0.stamp == s } }
    var newest: [Page] { pages.sorted { $0.stamp > $1.stamp } }
    var resting: Rest? { rests.filter { $0.ended == nil }.max { $0.start < $1.start } }
    var age: String? {
        guard let born else { return nil }
        let c = Stamp.cal.dateComponents([.year, .month], from: born, to: .now)
        return (c.year ?? 0) > 0 ? "\(c.year!)歳\(c.month ?? 0)か月" : "\(max(0, c.month ?? 0))か月"
    }
}

@Model final class Page {
    var stamp: Int
    var gait: Gait?
    var signs: [Sign]
    /// 散歩（分）
    var walk: Int
    /// ソファなどから飛びおりた回数
    var hops: Int
    var kilos: Double?
    var words: String
    @Attribute(.externalStorage) var photo: Data?
    var pup: Pup?

    init(stamp: Int, gait: Gait? = nil, signs: [Sign] = [], walk: Int = 0, hops: Int = 0, kilos: Double? = nil, words: String = "", photo: Data? = nil) {
        (self.stamp, self.gait, self.signs, self.walk, self.hops, self.kilos, self.words, self.photo) = (stamp, gait, signs, walk, hops, kilos, words, photo)
    }

    var fact: Fact { Fact(stamp: stamp, gait: gait, signs: Set(signs), walk: walk, hops: hops, kilos: kilos) }
}

/// 獣医さんに言われた安静。
@Model final class Rest {
    var start: Int
    var days: Int
    var ended: Int?
    var pup: Pup?
    init(start: Int, days: Int, ended: Int? = nil) { (self.start, self.days, self.ended) = (start, days, ended) }

    func day(_ today: Int) -> Int { Stamp.gap(start, today) + 1 }
    func left(_ today: Int) -> Int { max(0, days - Stamp.gap(start, today)) }
}
