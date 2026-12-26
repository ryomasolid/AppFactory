import Foundation

struct Hint: Identifiable, Equatable {
    var id: String
    var strong: Bool
    var title: String
    var text: String
}

/// 記録を読んで、病院に相談したい変化を見つける。
enum Hints {
    /// 生まれて6か月までは歯の色がまだうすい。
    static func isYoung(_ d: Degu, on key: String) -> Bool {
        guard let born = d.born, let day = DayKey.date(key), let grown = Calendar.current.date(byAdding: .month, value: 6, to: born) else { return false }
        return day < grown
    }

    static func all(degus: [Degu], leaves: [Leaf], today: String) -> [Hint] {
        let past = leaves.filter { $0.key <= today }.sorted { $0.key < $1.key }
        var out = degus.flatMap { d in [tooth(d, past, today), weight(d, past, today), mood(d, past, today)].compactMap { $0 } }
        if let w = water(past, today) { out.append(w) }
        if let s = sweets(past, today) { out.append(s) }
        return out.sorted { $0.strong && !$1.strong }
    }

    /// おとなの歯が白っぽい、または前（14〜120日前のいちばん濃い色）より2段うすい。
    static func tooth(_ d: Degu, _ leaves: [Leaf], _ today: String) -> Hint? {
        let list = leaves.compactMap { l in l.checks[d.id]?.tooth.map { (l.key, $0) } }
        guard let last = list.last, DayKey.gap(last.0, today) <= 30, !isYoung(d, on: last.0) else { return nil }
        let before = list.dropLast().filter { (14...120).contains(DayKey.gap($0.0, last.0)) }.map(\.1).max()
        let faded = before.map { $0.rawValue - last.1.rawValue >= 2 } ?? false
        if last.1 <= .cream || faded {
            return Hint(id: "tooth-\(d.id)", strong: true, title: "\(d.name)の歯の色がうすくなっています", text: "いまは「\(last.1.name)」。おとなのデグーの歯は、ふつうオレンジ色です。体の不調や栄養のかたよりのサインのことがあるので、病院でみてもらいましょう。")
        }
        return nil
    }

    /// 30日前までとくらべて −10%は強め、−5%・＋10%はお知らせ。
    static func weight(_ d: Degu, _ leaves: [Leaf], _ today: String) -> Hint? {
        let list = leaves.compactMap { l in l.checks[d.id]?.grams.map { (l.key, $0) } }
        guard let last = list.last, DayKey.gap(last.0, today) <= 14 else { return nil }
        let before = list.dropLast().filter { DayKey.gap($0.0, last.0) <= 30 }.map(\.1)
        guard let high = before.max(), let low = before.min(), low > 0 else { return nil }
        // 端数のずれを避けて整数でくらべる。
        let lost = (high - last.1) * 100
        if lost >= high * 10 {
            return Hint(id: "weight-\(d.id)", strong: true, title: "\(d.name)の体重が大きくへっています", text: "30日以内の\(high)gから\(last.1)gへ、\(lost / high)%へりました。牧草の食べ方と歯を見て、早めに病院へ。")
        }
        if lost >= high * 5 {
            return Hint(id: "weight-\(d.id)", strong: false, title: "\(d.name)の体重がへりぎみです", text: "30日以内の\(high)gから\(last.1)gへ。数日おきにはかって、続くか見てみましょう。")
        }
        if (last.1 - low) * 100 >= low * 10, !isYoung(d, on: last.0) {
            return Hint(id: "weight-\(d.id)", strong: false, title: "\(d.name)の体重がふえています", text: "30日で\(low)gから\(last.1)gへ。急にふえるのは、糖尿病などの前ぶれのこともあります。おやつの量も見直してみましょう。")
        }
        return nil
    }

    static func mood(_ d: Degu, _ leaves: [Leaf], _ today: String) -> Hint? {
        guard leaves.last(where: { $0.checks[d.id]?.mood != nil }).map({ $0.checks[d.id]?.mood == .quiet && DayKey.gap($0.key, today) <= 1 }) == true else { return nil }
        return Hint(id: "mood-\(d.id)", strong: false, title: "\(d.name)に元気がありません", text: "食べているか、フンが出ているか、息があらくないかを見てください。食べないときは待たずに病院へ。")
    }

    /// この3回の水の平均が、その前の2〜30日ぶんの平均の1.5倍以上。
    static func water(_ leaves: [Leaf], _ today: String) -> Hint? {
        let list = leaves.compactMap { l in l.waterML.map { (l.key, $0) } }.filter { DayKey.gap($0.0, today) <= 37 }
        guard list.count >= 8 else { return nil }
        let recent = list.suffix(3), base = list.dropLast(3)
        guard let first = recent.first, let last = recent.last, DayKey.gap(first.0, today) <= 7, DayKey.gap(last.0, today) <= 3 else { return nil }
        let r = Double(recent.map(\.1).reduce(0, +)) / 3, b = Double(base.map(\.1).reduce(0, +)) / Double(base.count)
        guard b > 0, r >= b * 1.5 else { return nil }
        return Hint(id: "water", strong: true, title: "お水のへりが多くなっています", text: "ふだんは\(Int(b.rounded()))mL、この3回は\(Int(r.rounded()))mL。水をたくさん飲むのは糖尿病のサインのことがあります。給水ボトルのもれや暑さも確かめて、続くなら病院へ。")
    }

    /// 7日以内に「あげない」食べもの。
    static func sweets(_ leaves: [Leaf], _ today: String) -> Hint? {
        let names = leaves.filter { (0..<7).contains(DayKey.gap($0.key, today)) }.flatMap(\.treats).filter { Food.find($0)?.light == .never }
        guard !names.isEmpty else { return nil }
        var seen = Set<String>()
        let list = names.filter { seen.insert($0).inserted }.joined(separator: "、")
        let toxic = names.contains { Food.find($0)?.why.contains("中毒") == true }
        return Hint(id: "sweets", strong: toxic, title: toxic ? "あぶない食べものを食べたようです" : "甘いものをひかえましょう", text: toxic ? "\(list)。中毒のおそれがあるので、いま元気でも病院に電話で相談してください。" : "この7日で \(list)。デグーは糖が苦手です。次のおやつは野草やハーブにしてみませんか。")
    }
}
