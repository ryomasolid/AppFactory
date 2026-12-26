import Foundation

/// いっしょに暮らすデグーの1匹。
struct Degu: Codable, Identifiable, Hashable {
    var id = UUID()
    var name: String
    var coat = Coat.agouti
    var born: Date?
}

enum Coat: String, Codable, CaseIterable, Identifiable {
    case agouti, blue, sand, black, pied
    var id: Self { self }
    var name: String {
        switch self {
        case .agouti: "アグーチ"
        case .blue: "ブルー"
        case .sand: "サンド"
        case .black: "ブラック"
        case .pied: "パイド"
        }
    }
}

/// 前歯の色。健康なおとなのデグーはオレンジ。
enum Tooth: Int, Codable, CaseIterable, Identifiable, Comparable {
    case white = 1, cream, yellow, orange, deep
    var id: Int { rawValue }
    static func < (l: Self, r: Self) -> Bool { l.rawValue < r.rawValue }
    var name: String { ["白", "クリーム", "黄色", "オレンジ", "こいオレンジ"][rawValue - 1] }
}

/// 1日1枚。ケージごとの記録（ひとこと・水・おやつ）と、1匹ずつのチェックを持つ。
struct Leaf: Codable, Equatable {
    /// "2026-12-27" の形。ファイル名にもなる。
    var key: String
    var words = ""
    var photo: String?
    var waterML: Int?
    var treats: [String] = []
    var checks: [UUID: Check] = [:]

    var isBlank: Bool { words.isEmpty && photo == nil && waterML == nil && treats.isEmpty && checks.values.allSatisfy(\.isBlank) }
}

struct Check: Codable, Equatable {
    var tooth: Tooth?
    var grams: Int?
    var mood: Mood?
    var isBlank: Bool { tooth == nil && grams == nil && mood == nil }
}

enum Mood: String, Codable, CaseIterable, Identifiable {
    case lively, usual, quiet
    var id: Self { self }
    var name: String { self == .lively ? "ごきげん" : self == .usual ? "いつもどおり" : "元気がない" }
    var icon: String { self == .lively ? "sun.max.fill" : self == .usual ? "leaf.fill" : "cloud.rain.fill" }
}

/// 日づけと "2026-12-27" の行き来。端末の暦が和暦でも西暦で書く。
enum DayKey {
    private static let cal: Calendar = { var c = Calendar(identifier: .gregorian); c.timeZone = .current; return c }()
    static func of(_ d: Date) -> String {
        let c = cal.dateComponents([.year, .month, .day], from: d)
        return String(format: "%04d-%02d-%02d", c.year!, c.month!, c.day!)
    }
    static func date(_ key: String) -> Date? {
        let n = key.split(separator: "-").compactMap { Int($0) }
        guard n.count == 3, let d = cal.date(from: DateComponents(year: n[0], month: n[1], day: n[2])), of(d) == key else { return nil }
        return d
    }
    static func gap(_ a: String, _ b: String) -> Int {
        guard let x = date(a), let y = date(b) else { return .max }
        return cal.dateComponents([.day], from: x, to: y).day ?? .max
    }
    static func shift(_ key: String, _ n: Int) -> String { of(cal.date(byAdding: .day, value: n, to: date(key) ?? Date())!) }
}
