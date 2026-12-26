import Foundation

enum Coat: String, Codable, CaseIterable, Identifiable {
    case wild, white, tuxedo, golden, silver
    var id: Self { self }
    var label: String {
        switch self {
        case .wild: "並うずら"
        case .white: "白"
        case .tuxedo: "タキシード"
        case .golden: "ゴールデン"
        case .silver: "シルバー"
        }
    }
}

enum Sex: String, Codable, CaseIterable, Identifiable {
    case hen, cock, unknown
    var id: Self { self }
    var label: String { self == .hen ? "メス" : self == .cock ? "オス" : "まだわからない" }
}

struct Quail: Codable, Identifiable, Hashable {
    var id = UUID()
    var name: String
    var coat = Coat.wild
    var sex = Sex.unknown
    var hatched: Date?
}

/// たまごの殻。ふつうでないものが続いたら知らせる。
enum Shell: String, Codable, CaseIterable, Identifiable {
    case good, pale, small, cracked, soft
    var id: Self { self }
    var label: String {
        switch self {
        case .good: "ふつう"
        case .pale: "もようがうすい"
        case .small: "とても小さい"
        case .cracked: "ひび・うすい殻"
        case .soft: "やわらかい"
        }
    }
    var weak: Bool { self == .cracked || self == .soft }
}

struct Egg: Codable, Identifiable, Hashable {
    var id = UUID()
    var day: Date
    var shell = Shell.good
}

/// 気になるようす。
enum Trouble: String, Codable, CaseIterable, Identifiable {
    case strain, tail, puffed, breath, moult, noFood
    var id: Self { self }
    var label: String {
        switch self {
        case .strain: "いきんでいる"
        case .tail: "しっぽを上下にふる"
        case .puffed: "ふくらんで動かない"
        case .breath: "口をあけて息をする"
        case .moult: "羽がぬける（換羽）"
        case .noFood: "食べていない"
        }
    }
    var bound: Bool { self == .strain || self == .tail || self == .puffed }
}

/// 1日1枚のひとこと。
struct Note: Codable, Hashable {
    var words = ""
    var photo: String?
    var troubles: [Trouble] = []
    var weights: [UUID: Double] = [:]
    var blank: Bool { words.isEmpty && photo == nil && troubles.isEmpty && weights.isEmpty }
}

struct Clutch: Codable, Identifiable, Hashable {
    var id = UUID()
    var start: Date
    var eggs: Int
    /// 生まれた数。nil なら、まだあたためている。
    var born: Int?
}

enum Wish: String, Codable { case lay, rest }

struct LightPlan: Codable, Hashable {
    var on = 6 * 60
    var off = 20 * 60
    var wish = Wish.lay
    /// 夜をまたぐ設定でも正しく数える。
    var minutes: Int { (off - on + 1440) % 1440 }
}

struct CoopData: Codable {
    var kind = "korotama"
    var quails: [Quail] = []
    var eggs: [Egg] = []
    /// キーは "2026-12-27"
    var notes: [String: Note] = [:]
    var clutches: [Clutch] = []
    var light = LightPlan()
}

extension Date {
    static let cal: Calendar = { var c = Calendar(identifier: .gregorian); c.locale = Locale(identifier: "ja_JP"); return c }()
    var dawn: Date { Date.cal.startOfDay(for: self) }
    func plus(_ n: Int) -> Date { Date.cal.date(byAdding: .day, value: n, to: self)! }
    /// この日から `other` までの日数
    func days(to other: Date) -> Int { Date.cal.dateComponents([.day], from: dawn, to: other.dawn).day ?? 0 }
    var key: String { say("yyyy-MM-dd") }
    func say(_ f: String) -> String { let d = DateFormatter(); d.calendar = Date.cal; d.locale = Date.cal.locale; d.dateFormat = f; return d.string(from: self) }
}
