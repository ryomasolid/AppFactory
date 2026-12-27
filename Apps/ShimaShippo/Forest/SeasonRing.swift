import Foundation

/// 季節の輪と、冬眠しかけの見はり。数字は飼育の解説から取っためやす。
enum SeasonRing {
    /// 室温の帯：20〜25℃がすすめられ、15℃を下回らせない。10℃より下は冬眠しかけのおそれ
    enum Room: Equatable {
        case danger, chilly, coolish, comfy, warm, hot
        init(_ t: Double) {
            switch t {
            case ..<10: self = .danger
            case ..<15: self = .chilly
            case ..<20: self = .coolish
            case ...25: self = .comfy
            case ..<28: self = .warm
            default: self = .hot
            }
        }
        var label: String {
            switch self {
            case .danger: "冷えすぎ"
            case .chilly: "寒い"
            case .coolish: "すこし低め"
            case .comfy: "ちょうどいい"
            case .warm: "すこし暑い"
            case .hot: "暑すぎ"
            }
        }
    }

    struct Word: Identifiable, Equatable {
        enum Weight: Int { case tip, watch, urgent }
        var id: String
        var weight: Weight
        var title: String
        var body: String
    }

    static func words(for c: Chipmunk, today: Date) -> [Word] {
        var w: [Word] = []
        let near = c.notes.filter { (0...1).contains(Cal.days($0.day, today)) }.max { $0.day < $1.day }
        let room = near?.room.map(Room.init)

        if near?.sleep == .cold {
            w.append(Word(id: "cold", weight: .urgent, title: "冬眠しかけかもしれません", body: "部屋をゆっくり暖めて、すぐ動物病院に電話を。ゆすったり、熱いもので急に温めたりしないでください。"))
        } else if near?.sleep == .nested, room == .danger || room == .chilly {
            w.append(Word(id: "nested", weight: .urgent, title: "寒くて 起きられないのかも", body: "巣から出ない日と 低い室温が 重なっています。部屋を20℃以上にして、反応がなければ すぐ病院へ。"))
        } else if room == .danger || room == .chilly {
            w.append(Word(id: "chill", weight: .watch, title: "部屋が寒すぎます", body: "15℃を下回らないように。ケージの外から、パネルヒーターなどで逃げ場を残して温めます。"))
        }
        if room == .hot { w.append(Word(id: "hot", weight: .watch, title: "部屋が暑すぎます", body: "日かげで風の通る所へ。よだれ・ぐったりがあれば、すぐ病院へ。")) }

        if let d = drop(c, today: today) {
            w.append(Word(id: "drop", weight: .watch, title: "体重が \(Int((d * 100).rounded()))% 減りました", body: "食べる量と 歯・ほおぶくろを見て、早めに相談しましょう。春先は秋に太った分が もどることもあります。"))
        }
        if let days = freshDays(c, today: today), days >= 2 {
            w.append(Word(id: "fresh", weight: .watch, title: "巣箱に 生ものが のこっているかも", body: "野菜や くだものを あげて\(days)日。かくした分が いたむ前に、生ものだけ 片づけましょう。木の実は 残してあげて。"))
        }
        if let r = wildRun(c, today: today), r >= 3 {
            w.append(Word(id: "wild", weight: .tip, title: "荒ぶる時期、\(r)日目", body: "きらわれたのでは ありません。手を入れず、そうじは 巣箱に入っている間に。おだやかな日が 3日つづいたら、おわりの合図です。"))
        }
        return w.sorted { $0.weight.rawValue > $1.weight.rawValue }
    }

    /// 荒ぶる時期が何日つづいているか。おだやかな記録が3つ続いたら、そこで終わり。
    static func wildRun(_ c: Chipmunk, today: Date) -> Int? {
        guard let first = wildSpans(c).last, first.upperBound == nil else { return nil }
        guard let last = c.notes.last(where: { $0.mood != nil }), Cal.days(last.day, today) <= 14 else { return nil }
        return Cal.days(first.lowerBound, today) + 1
    }

    struct Span: Equatable { var lowerBound: Date; var upperBound: Date? }

    static func wildSpans(_ c: Chipmunk) -> [Span] {
        var out: [Span] = [], open: Date?, lastWild: Date?, calm = 0
        for n in c.notes.sorted(by: { $0.day < $1.day }) {
            guard let m = n.mood else { continue }
            if m.rawValue >= Mood.prickly.rawValue {
                if open == nil { open = n.day }
                lastWild = n.day; calm = 0
            } else if let o = open {
                calm += 1
                if calm == 3 { out.append(Span(lowerBound: o, upperBound: lastWild)); open = nil; calm = 0 }
            }
        }
        if let o = open { out.append(Span(lowerBound: o, upperBound: nil)) }
        return out
    }

    /// 生ものをあげてから、片づけるまでの日数
    static func freshDays(_ c: Chipmunk, today: Date) -> Int? {
        let clean = c.notes.filter(\.tidied).map(\.day).max()
        let gave = c.notes.filter { n in n.foods.contains { $0.spoils } && (clean.map { n.day > $0 } ?? true) }.map(\.day).min()
        guard let gave else { return nil }
        let d = Cal.days(gave, today)
        return d <= 30 ? d : nil
    }

    /// この60日の いちばん重い日から 10% 以上へったとき
    static func drop(_ c: Chipmunk, today: Date) -> Double? {
        let w = c.notes.filter { $0.grams != nil && (0...60).contains(Cal.days($0.day, today)) }
        guard w.count >= 2, let last = w.last?.grams, let top = w.dropLast().compactMap(\.grams).max(), top > 0 else { return nil }
        let r = (top - last) / top
        return r >= 0.1 ? r : nil
    }

    /// 1年の輪。1月1日から52週、その週に多かった きげん（同じ数なら 荒いほう）。
    static func ring(_ c: Chipmunk, year: Int) -> [Mood?] {
        var tally = [[Mood: Int]](repeating: [:], count: 52)
        for n in c.notes where Cal.g.component(.year, from: n.day) == year {
            guard let m = n.mood else { continue }
            tally[min(51, (Cal.g.ordinality(of: .day, in: .year, for: n.day)! - 1) / 7)][m, default: 0] += 1
        }
        return tally.map { $0.max { ($0.value, $0.key.rawValue) < ($1.value, $1.key.rawValue) }?.key }
    }
}

enum Num {
    static func read(_ s: String, _ range: ClosedRange<Double>) -> Double? {
        let t = (s.applyingTransform(.fullwidthToHalfwidth, reverse: false) ?? s).trimmingCharacters(in: .whitespaces).replacingOccurrences(of: ",", with: ".")
        guard let v = Double(t), range.contains(v) else { return nil }
        return v
    }
    static func show(_ v: Double) -> String { v == v.rounded() ? String(Int(v)) : String(format: "%.1f", v) }
}
