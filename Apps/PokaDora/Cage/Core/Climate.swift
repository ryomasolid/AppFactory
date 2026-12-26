import Foundation

/// 判定に使う1日分の数字。画面や保存のしくみからは切りはなしてある。
struct Fact {
    var stamp: Int
    var hot: Double? = nil
    var cool: Double? = nil
    var greens = 0
    var bugs = 0
    var calcium = false
    var weight: Double? = nil
    var mood: Mood? = nil
    var signs: [Sign] = []
}

enum Heat: Equatable {
    case cold, mild, good, hot, danger

    /// ホットスポットの表面温度。38〜43℃を「ちょうどいい」とする。
    static func basking(_ t: Double) -> Heat { t < 35 ? .cold : t < 38 ? .mild : t <= 43 ? .good : t <= 46 ? .hot : .danger }
    /// すずしい側の気温。
    static func shade(_ t: Double) -> Heat { t < 18 ? .cold : t < 21 ? .mild : t <= 29 ? .good : t <= 32 ? .hot : .danger }

    var word: String {
        switch self {
        case .cold: "ひくい"
        case .mild: "すこし低め"
        case .good: "ちょうどいい"
        case .hot: "すこし高め"
        case .danger: "高すぎ"
        }
    }
}

/// 年齢でかわる、野菜と虫のめやす。
struct Plate: Equatable {
    var title: String
    /// 野菜の割合（0〜1）
    var greens: Double

    static func ideal(months: Int?) -> Plate {
        guard let m = months else { return Plate(title: "おとな", greens: 0.75) }
        return m < 6 ? Plate(title: "ベビー（〜6か月）", greens: 0.3) : m < 12 ? Plate(title: "ヤング（6〜12か月）", greens: 0.5) : Plate(title: "おとな（1歳〜）", greens: 0.75)
    }

    /// 7日間の割合。食べた日が3日より少ないときは出さない。
    static func week(_ facts: [Fact], today: Date = .now) -> Double? {
        let r = facts.filter { $0.stamp > Stamp.back(7, from: today) && $0.stamp <= Stamp.of(today) && $0.greens + $0.bugs > 0 }
        guard r.count >= 3 else { return nil }
        let g = r.map(\.greens).reduce(0, +), b = r.map(\.bugs).reduce(0, +)
        return Double(g) / Double(g + b)
    }
}

/// UVB ライトの残り。見た目が明るくても紫外線は弱くなっていく。
struct Lamp {
    var used: Int
    var total: Int
    var left: Int { total - used }
    var ratio: Double { min(1, max(0, Double(left) / Double(max(1, total)))) }

    init?(since: Date?, months: Int, today: Date = .now) {
        guard let since, let end = Calendar.jp.date(byAdding: .month, value: months, to: since) else { return nil }
        let days = { (a: Date, b: Date) in Calendar.jp.dateComponents([.day], from: Calendar.jp.startOfDay(for: a), to: Calendar.jp.startOfDay(for: b)).day ?? 0 }
        (used, total) = (max(0, days(since, today)), days(since, end))
    }
}

struct Notice: Identifiable, Equatable {
    var id: String
    var urgent: Bool
    var title: String
    var text: String
}

enum Lookout {
    static func scan(_ facts: [Fact], months: Int?, lamp: Lamp?, resting: Bool, today: Date = .now) -> [Notice] {
        let past = facts.filter { $0.stamp <= Stamp.of(today) }.sorted { $0.stamp > $1.stamp }
        let near = past.filter { $0.stamp > Stamp.back(2, from: today) }
        let week = past.filter { $0.stamp > Stamp.back(7, from: today) }
        var out: [Notice] = []

        let bad = Set(near.flatMap(\.signs).filter(\.urgent))
        if !bad.isEmpty {
            out.append(Notice(id: "sign", urgent: true, title: Sign.allCases.filter(bad.contains).map(\.name).joined(separator: "・"), text: "骨や呼吸の病気がかくれていることがあります。早めに、は虫類を診られる病院へ相談してください。"))
        }
        if let t = near.first(where: { $0.hot != nil })?.hot {
            switch Heat.basking(t) {
            case .danger: out.append(Notice(id: "hot", urgent: true, title: "バスキングが \(t.short)℃", text: "やけどのおそれがあります。ライトを高くするか、弱いものにかえましょう。"))
            case .cold: out.append(Notice(id: "hot", urgent: false, title: "バスキングが \(t.short)℃", text: "体が温まらないと、食べたものをうまく消化できません。38〜43℃がめやすです。"))
            default: break
            }
        }
        if let t = near.first(where: { $0.cool != nil })?.cool, Heat.shade(t) == .danger {
            out.append(Notice(id: "cool", urgent: true, title: "すずしい側も \(t.short)℃", text: "逃げ場がありません。風を通すか、部屋を冷やしましょう。"))
        }
        if let lamp {
            if lamp.left <= 0 { out.append(Notice(id: "lamp", urgent: false, title: "UVB ライトの交換時期です", text: "まだ明るくても、紫外線は弱くなっています。")) }
            else if lamp.left <= 14 { out.append(Notice(id: "lamp", urgent: false, title: "UVB ライトの交換まで あと\(lamp.left)日", text: "かわりのライトを用意しておきましょう。")) }
        }
        let weights = past.filter { $0.weight != nil }
        if let now = weights.first, now.stamp > Stamp.back(14, from: today), let w = now.weight,
           let top = weights.dropFirst().filter({ $0.stamp > Stamp.back(30, from: today) }).compactMap(\.weight).max(), top > 0 {
            let drop = (top - w) / top
            if drop >= 0.05 { out.append(Notice(id: "weight", urgent: drop >= 0.1, title: "体重が \(Int((drop * 100).rounded()))% へっています", text: "30日以内でいちばん重かった \(top.short)g とくらべました。\(drop >= 0.1 ? "早めに病院へ相談してください。" : "食べる量とフンも見ておきましょう。")")) }
        }
        let last3 = past.prefix(3)
        if !resting, last3.count == 3, last3.last!.stamp > Stamp.back(5, from: today), last3.allSatisfy({ $0.greens + $0.bugs == 0 }) {
            out.append(Notice(id: "fast", urgent: false, title: "3日つづけて食べていません", text: "まず温度をたしかめて。冬の休み（ブルメーション）なら、プロフィールで「冬の休み中」にできます。"))
        }
        if week.filter({ $0.bugs > 0 }).count >= 3, !week.contains(where: \.calcium) {
            out.append(Notice(id: "calcium", urgent: false, title: "カルシウムの記録が 7日ありません", text: "虫にまぶして、骨の弱りを防ぎましょう。"))
        }
        if let share = Plate.week(facts, today: today) {
            let ideal = Plate.ideal(months: months)
            if share < ideal.greens - 0.25 { out.append(Notice(id: "plate", urgent: false, title: "この7日間は 虫が多め", text: "\(ideal.title)は、野菜 \(Int(ideal.greens * 100))% くらいがめやすです。")) }
            if share > ideal.greens + 0.25 { out.append(Notice(id: "plate", urgent: false, title: "この7日間は 野菜が多め", text: "\(ideal.title)は、虫 \(Int((1 - ideal.greens) * 100))% くらいがめやすです。")) }
        }
        return out.sorted { $0.urgent && !$1.urgent }
    }
}

extension Double {
    /// 40.0 → "40"、38.5 → "38.5"
    var short: String { truncatingRemainder(dividingBy: 1) == 0 ? String(Int(self)) : String(format: "%.1f", self) }
}
