import Foundation

/// ホームに出すお知らせ。
struct Notice: Identifiable, Equatable {
    enum Level { case urgent, care, tip }
    var id: String
    var level: Level
    var title: String
    var body: String
}

/// 記録から気になる変化を見つける。画面や保存のしくみには触らない。
enum Watch {
    struct Weigh { var day: Date; var grams: Double }
    struct Fright { var at: Date; var lampOn: Bool; var harm: Harm }

    static func days(from a: Date, to b: Date) -> Int {
        let c = Calendar.current
        return c.dateComponents([.day], from: c.startOfDay(for: a), to: c.startOfDay(for: b)).day ?? 0
    }

    /// 前の2週間でいちばん重かった日とくらべる。10%で受診、5%で様子見。
    static func weight(_ list: [Weigh], now: Date) -> Notice? {
        let sorted = list.filter { $0.day <= now }.sorted { $0.day < $1.day }
        guard let last = sorted.last, days(from: last.day, to: now) <= 7 else { return nil }
        let before = sorted.dropLast().filter { days(from: $0.day, to: last.day) <= 14 }
        guard let top = before.max(by: { $0.grams < $1.grams }), top.grams > 0 else { return nil }
        let rate = (top.grams - last.grams) / top.grams
        guard rate >= 0.05 else { return nil }
        let percent = Int((rate * 100).rounded(.down))
        let fact = "2週間以内の\(gram(top.grams))から\(gram(last.grams))へ、\(percent)%へっています。"
        if rate >= 0.10 {
            return Notice(id: "weight", level: .urgent, title: "体重が急にへっています", body: fact + "食欲やフンも見て、早めに鳥を診られる病院に相談してください。")
        }
        return Notice(id: "weight", level: .care, title: "体重がへりぎみです", body: fact + "毎朝おなじ時間にはかって、つづくか見てみましょう。")
    }

    static func panic(_ list: [Fright], now: Date) -> [Notice] {
        var out: [Notice] = []
        if list.contains(where: { $0.harm == .blood && $0.at <= now && now.timeIntervalSince($0.at) < 48 * 3600 }) {
            out.append(Notice(id: "blood", level: .urgent, title: "パニックで血が出ました", body: "血が止まらないときは、すぐに病院へ。止まっていても、つばさの動きや元気をよく見てあげてください。"))
        }
        let month = list.filter { $0.at <= now && days(from: $0.at, to: now) < 30 }
        let dark = month.filter { !$0.lampOn }.count
        if dark >= 2 {
            out.append(Notice(id: "lamp", level: .tip, title: "夜の明かりをためしてみませんか", body: "30日で\(month.count)回のうち\(dark)回は、明かりなしの夜でした。小さな明かりを残すと、起きにくくなることがあります。"))
        } else if month.count >= 4 {
            out.append(Notice(id: "often", level: .care, title: "パニックがつづいています", body: "30日で\(month.count)回です。ケージの場所や物音を見直し、つづくときは病院にも相談してください。"))
        }
        return out
    }

    /// 食べない＋フンが少ない、は早めに。
    static func today(appetite: Appetite?, dropping: Dropping?) -> Notice? {
        switch (appetite, dropping) {
        case (.bad, .few): Notice(id: "today", level: .urgent, title: "食べず、フンも少ないようです", body: "小さな鳥は、食べない時間が長いと急に弱ります。保温して、早めに病院に相談してください。")
        case (.bad, _): Notice(id: "today", level: .care, title: "きょうは食べていません", body: "体重とフンを確かめてください。元気がないときは、待たずに病院へ。")
        default: nil
        }
    }

    /// 冠羽が「ぺたん」の日が、この1週間で3日以上。
    static func crest(_ list: [(day: Date, crest: Crest)], now: Date) -> Notice? {
        let flat = list.filter { $0.crest == .flat && (0..<7).contains(days(from: $0.day, to: now)) }.count
        guard flat >= 3 else { return nil }
        return Notice(id: "crest", level: .care, title: "とさかが「ぺたん」の日が多めです", body: "この1週間で\(flat)日ありました。こわがる物や音が近くにないか、見てあげましょう。")
    }

    /// 最後のパニックからの日数。記録がなければ nil。
    static func quietNights(_ last: Date?, now: Date) -> Int? {
        last.map { max(0, days(from: $0, to: now)) }
    }

    static func gram(_ g: Double) -> String {
        g == g.rounded() ? "\(Int(g))g" : String(format: "%.1fg", g)
    }

    /// 誕生日・お迎え日のお祝い。2月29日生まれは平年の2月28日に祝う。
    static func party(name: String, hatched: Date?, welcomed: Date?, now: Date) -> String? {
        func years(_ d: Date?) -> Int? {
            guard let d else { return nil }
            let c = Calendar.current
            let y = c.component(.year, from: now) - c.component(.year, from: d)
            guard y > 0, let day = c.date(byAdding: .year, value: y, to: c.startOfDay(for: d)) else { return nil }
            return c.isDate(day, inSameDayAs: now) ? y : nil
        }
        if let y = years(hatched) { return "きょうは\(name)の\(y)歳の誕生日！" }
        if let y = years(welcomed) { return "\(name)をおむかえして\(y)年！" }
        return nil
    }

    static func age(_ hatched: Date?, now: Date) -> String? {
        guard let hatched, hatched <= now else { return nil }
        let c = Calendar.current.dateComponents([.year, .month], from: hatched, to: now)
        let y = c.year ?? 0, m = c.month ?? 0
        return y == 0 ? "\(m)か月" : "\(y)歳\(m)か月"
    }
}
