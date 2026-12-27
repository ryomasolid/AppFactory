import Foundation

/// 1ぴき分の手帳。まるごと JSON で1ファイルに持つ。写真だけ別ファイル。
struct Chipmunk: Codable, Identifiable, Equatable {
    var id = UUID()
    var name: String
    var sex: Sex = .unknown
    var birthday: Date?
    var notes: [Note] = []

    enum Sex: String, Codable, CaseIterable, Identifiable {
        case male = "オス", female = "メス", unknown = "わからない"
        var id: Self { self }
    }

    func note(on day: Date) -> Note? { notes.first { Cal.same($0.day, day) } }
    var latest: Note? { notes.max { $0.day < $1.day } }

    mutating func put(_ n: Note) {
        notes.removeAll { Cal.same($0.day, n.day) }
        notes.append(n)
        notes.sort { $0.day < $1.day }
    }
}

/// ごきげん。上から2つは、秋冬に出やすい「荒ぶる時期」。
enum Mood: Int, Codable, CaseIterable, Identifiable {
    case sweet, normal, prickly, wild
    var id: Int { rawValue }
    var label: String { ["あまえんぼ", "いつもどおり", "ピリピリ", "荒ぶる"][rawValue] }
    var hint: String { ["手に乗る・よってくる", "ふだんのようす", "手を出すとおこる", "とびかかる・かみつく"][rawValue] }
    var face: String { ["heart.fill", "leaf.fill", "bolt.fill", "flame.fill"][rawValue] }
}

/// 起きぐあい。
enum Sleep: Int, Codable, CaseIterable, Identifiable {
    case lively, lazy, nested, cold
    var id: Int { rawValue }
    var label: String { ["元気に走る", "よく寝る", "巣から出ない", "冷たくて動かない"][rawValue] }
}

struct Note: Codable, Equatable, Identifiable {
    var day: Date
    var mood: Mood?
    var sleep: Sleep?
    /// 部屋の温度（℃）
    var room: Double?
    /// 体重（g）
    var grams: Double?
    var foods: Set<Food> = []
    /// 巣箱の生ものを片づけた
    var tidied = false
    var memo = ""
    var photo: String?
    var id: Date { day }

    var isBlank: Bool { mood == nil && sleep == nil && room == nil && grams == nil && foods.isEmpty && !tidied && memo.isEmpty && photo == nil }
}

enum Food: String, Codable, CaseIterable, Identifiable {
    case pellet, seed, nut, green, fruit, bug
    var id: String { rawValue }
    var label: String {
        switch self {
        case .pellet: "ペレット"
        case .seed: "たね・穀物"
        case .nut: "木の実"
        case .green: "野菜・野草"
        case .fruit: "くだもの"
        case .bug: "虫・たんぱく"
        }
    }
    /// 巣箱にためると いたむもの
    var spoils: Bool { self == .green || self == .fruit || self == .bug }
}

enum Cal {
    static let g: Calendar = { var c = Calendar(identifier: .gregorian); c.locale = Locale(identifier: "ja_JP"); return c }()
    static func same(_ a: Date, _ b: Date) -> Bool { g.isDate(a, inSameDayAs: b) }
    static func start(_ d: Date) -> Date { g.startOfDay(for: d) }
    static func add(_ n: Int, to d: Date) -> Date { g.date(byAdding: .day, value: n, to: d)! }
    static func days(_ a: Date, _ b: Date) -> Int { g.dateComponents([.day], from: start(a), to: start(b)).day! }
    static func text(_ d: Date) -> String { d.formatted(.dateTime.month().day().weekday().locale(Locale(identifier: "ja_JP"))) }
}
