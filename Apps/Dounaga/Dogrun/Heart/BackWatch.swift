import Foundation

/// 判定に使う1日分の写し。保存のしくみとは切りはなす。
struct Fact: Equatable {
    var stamp: Int
    var gait: Gait? = nil
    var signs: Set<Sign> = []
    var walk = 0
    var hops = 0
    var kilos: Double? = nil
}

struct Heads: Identifiable, Equatable {
    enum Level: Int { case tip, care, now }
    var id: String
    var level: Level
    var title: String
    var text: String
}

/// 腰・体重・ジャンプの気づき。数字の線はめやすで、診断ではない。
enum BackWatch {
    /// 理想より 10% 重いと腰に負担（PetMD）
    static let heavy = 1.10
    /// 7日で何回飛びおりたら知らせるか（アプリで決めためやす）
    static let hopLine = 10

    static func look(_ facts: [Fact], ideal: Double?, today: Int, restLeft: Int?) -> [Heads] {
        var out: [Heads] = []
        let recent = facts.filter { (0...1).contains(Stamp.gap($0.stamp, today)) }.sorted { $0.stamp > $1.stamp }
        let last = recent.first
        let signs = last?.signs ?? []

        if last?.gait == .down || signs.contains(.noPee) {
            out.append(Heads(id: "now", level: .now, title: "すぐ動物病院へ", text: "\(last?.gait == .down ? "後ろ足で立てない" : "おしっこが出ない")のは、急ぐサインです。体を水平に支えて、夜でも電話で相談してください。"))
        } else if last?.gait == .wobbly || signs.contains(.scuff) {
            out.append(Heads(id: "wobbly", level: .now, title: "きょうのうちに受診を", text: "ふらつきや足の引きずりは、椎間板ヘルニアのサインのことがあります。歩かせず、せまい場所で休ませましょう。"))
        } else if last?.gait == .sore || signs.count >= 2 {
            out.append(Heads(id: "sore", level: .care, title: "腰か首が痛いのかも", text: "段差と散歩をひかえて、早めに動物病院で相談しましょう。人の痛み止めは使わないでください。"))
        }

        let week = facts.filter { (0..<7).contains(Stamp.gap($0.stamp, today)) }
        let hops = week.reduce(0) { $0 + $1.hops }
        if let restLeft, restLeft > 0, let last, last.walk > 0 || last.hops > 0 {
            out.append(Heads(id: "rest", level: .care, title: "いまは安静の期間です", text: "元気に見えても、動きすぎはぶり返しのもと。散歩を始める日は獣医さんと決めましょう。"))
        } else if hops >= hopLine {
            out.append(Heads(id: "hops", level: .tip, title: "7日で\(hops)回 飛びおりました", text: "着地のしょうげきは腰にかかります。ソファの前に、すべらないステップやスロープを。"))
        }

        if let ideal, ideal > 0, let kg = facts.filter({ $0.kilos != nil }).max(by: { $0.stamp < $1.stamp })?.kilos {
            if kg >= ideal * heavy {
                out.append(Heads(id: "heavy", level: .care, title: "理想より \(Say.kg(kg - ideal)) 重めです", text: "体重は腰への負担に直結します。おやつの量から見直しましょう。"))
            } else if kg <= ideal * 0.9 {
                out.append(Heads(id: "light", level: .care, title: "理想より \(Say.kg(ideal - kg)) 軽めです", text: "食べる量や便のようすも見て、つづくときは相談しましょう。"))
            }
        }
        return out.sorted { $0.level.rawValue > $1.level.rawValue }
    }

    /// 長い犬の体に使う、古い日から今日までの並び。
    static func body(_ facts: [Fact], days: Int, today: Int) -> [Link] {
        (0..<days).reversed().map { back in
            let s = Stamp.move(today, -back)
            let f = facts.first { $0.stamp == s }
            return Link(stamp: s, gait: f == nil ? nil : (f!.gait ?? .fine))
        }
    }
}

/// 長い犬の、体のひと節。
struct Link: Identifiable, Equatable {
    var stamp: Int
    var gait: Gait?
    var id: Int { stamp }
}

enum Say {
    static func kg(_ v: Double) -> String { String(format: "%.1fkg", v) }
    static func day(_ s: Int) -> String { Stamp.date(s).formatted(.dateTime.month().day().weekday().locale(Locale(identifier: "ja_JP"))) }
    static func month(_ s: Int) -> String { "\(s / 10000)年\(s / 100 % 100)月" }
    /// 全角の数字やカンマも受けつける
    static func number(_ t: String) -> Double? {
        let h = (t.applyingTransform(.fullwidthToHalfwidth, reverse: false) ?? t).replacingOccurrences(of: ",", with: ".").trimmingCharacters(in: .whitespaces)
        return Double(h).flatMap { $0 > 0 && $0 < 60 ? $0 : nil }
    }
}
