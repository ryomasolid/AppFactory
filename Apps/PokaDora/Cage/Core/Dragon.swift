import Foundation
import SwiftData

enum Morph: String, Codable, CaseIterable, Identifiable {
    case normal, red, citrus, white
    var id: Self { self }
    var name: String { ["normal": "ノーマル", "red": "レッド", "citrus": "シトラス", "white": "ホワイト・ゼロ"][rawValue]! }
}

/// ひげと手で伝わる気分。
enum Mood: String, Codable, CaseIterable, Identifiable {
    case calm, wave, sleepy, black
    var id: Self { self }
    var name: String { ["calm": "まったり", "wave": "手をふる", "sleepy": "ねむい", "black": "黒ひげ"][rawValue]! }
}

/// 体のようす。急いだほうがよいものは `urgent`。
enum Sign: String, Codable, CaseIterable, Identifiable {
    case shed, tremble, jaw, gape, eyes
    var id: Self { self }
    var name: String { ["shed": "脱皮中", "tremble": "足がふるえる", "jaw": "あごがやわらかい・はれ", "gape": "苦しそうな口呼吸", "eyes": "目がくぼむ"][rawValue]! }
    var urgent: Bool { self != .shed }
}

@Model final class Dragon {
    @Attribute(.unique) var uid: UUID
    var name: String
    var morphRaw: String
    var born: Date?
    var joined: Date
    /// UVB ライトをつけはじめた日と、交換の目安（か月）。
    var lampSince: Date?
    var lampMonths: Int
    /// 冬の休み（ブルメーション）のあいだは、食べないことをお知らせしない。
    var resting: Bool
    @Relationship(deleteRule: .cascade, inverse: \Day.dragon) var days: [Day] = []

    init(uid: UUID = UUID(), name: String, morph: Morph = .normal, born: Date? = nil, joined: Date = .now, lampSince: Date? = nil, lampMonths: Int = 12, resting: Bool = false) {
        (self.uid, self.name, morphRaw, self.born, self.joined) = (uid, name, morph.rawValue, born, joined)
        (self.lampSince, self.lampMonths, self.resting) = (lampSince, lampMonths, resting)
    }

    var morph: Morph { get { Morph(rawValue: morphRaw) ?? .normal } set { morphRaw = newValue.rawValue } }
    var sorted: [Day] { days.sorted { $0.stamp > $1.stamp } }
    func day(_ stamp: Int) -> Day? { days.first { $0.stamp == stamp } }
    func months(at date: Date = .now) -> Int? { born.map { max(0, Calendar.jp.dateComponents([.month], from: $0, to: date).month ?? 0) } }
}

@Model final class Day {
    /// 20261227 のような日付。1匹につき1日1件。
    var stamp: Int
    var hot: Double?
    var cool: Double?
    var greens: Int = 0
    var bugs: Int = 0
    var calcium: Bool = false
    var poop: Bool = false
    var weight: Double?
    var moodRaw: String?
    var signs: [String] = []
    var words: String = ""
    @Attribute(.externalStorage) var photo: Data?
    var dragon: Dragon?

    init(stamp: Int) { self.stamp = stamp }

    var mood: Mood? { moodRaw.flatMap(Mood.init) }
    var marks: [Sign] { signs.compactMap(Sign.init) }
    var fact: Fact { Fact(stamp: stamp, hot: hot, cool: cool, greens: greens, bugs: bugs, calcium: calcium, weight: weight, mood: mood, signs: marks) }
}

extension Calendar {
    static let jp: Calendar = { var c = Calendar(identifier: .gregorian); c.locale = Locale(identifier: "ja_JP"); return c }()
}

enum Stamp {
    static func of(_ d: Date) -> Int { let c = Calendar.jp.dateComponents([.year, .month, .day], from: d); return c.year! * 10000 + c.month! * 100 + c.day! }
    static func date(_ s: Int) -> Date { Calendar.jp.date(from: DateComponents(year: s / 10000, month: s / 100 % 100, day: s % 100)) ?? .now }
    static func back(_ n: Int, from d: Date = .now) -> Int { of(Calendar.jp.date(byAdding: .day, value: -n, to: d)!) }
    static func text(_ s: Int, _ f: String = "M月d日（E）") -> String { let k = DateFormatter(); k.calendar = .jp; k.locale = Calendar.jp.locale; k.dateFormat = f; return k.string(from: date(s)) }
}
