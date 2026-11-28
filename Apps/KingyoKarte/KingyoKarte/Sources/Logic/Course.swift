import Foundation

/// 気づき。
struct Alert: Equatable, Identifiable {
    enum Tone: Int, Comparable {
        case note, caution, act
        static func < (a: Tone, b: Tone) -> Bool { a.rawValue < b.rawValue }
    }

    var tone: Tone
    var head: String
    var body: String
    var id: String { head }

    init(_ tone: Tone, _ head: String, _ body: String) {
        self.tone = tone
        self.head = head
        self.body = body
    }
}

/// 治療の進み具合。
enum Course {
    /// 何日目か（1日目から）。
    static func day(_ p: CurePlan, now: Date) -> Int { Cal.gap(p.start, p.end ?? now) + 1 }

    /// 最後に水を換えた日（治療を始めた日もふくむ）。
    static func lastChange(_ p: CurePlan, _ log: [DayEntry]) -> Date {
        log.filter(\.changed).map(\.day).max() ?? p.start
    }

    static func checkedToday(_ log: [DayEntry], now: Date) -> Bool {
        log.contains { Cal.same($0.day, now) && ($0.temp != nil || $0.mood != nil || $0.changed || $0.ate != nil) }
    }

    /// 最近の様子の流れ。
    enum Trend: Equatable { case improving, steady, worsening, unknown }

    static func trend(_ log: [DayEntry]) -> Trend {
        let moods = log.compactMap(\.mood)
        guard let last = moods.last else { return .unknown }
        if moods.suffix(2) == [.worse, .worse] { return .worsening }
        if moods.count >= 3, moods.suffix(3).allSatisfy({ $0 == .better }) { return .improving }
        if last == .worse { return .worsening }
        if last == .better { return .improving }
        return .steady
    }

    static func alerts(_ p: CurePlan, _ log: [DayEntry], fishName: String, now: Date) -> [Alert] {
        guard p.end == nil else { return [] }
        var out: [Alert] = []
        let d = day(p, now: now)
        let moods = log.compactMap(\.mood)
        if moods.suffix(2) == [.worse, .worse] {
            out.append(Alert(.act, "\(fishName)が2日つづけて悪化", "方法や薬を見直しましょう。急に悪くなるときは、金魚にくわしいお店や動物病院に相談を。"))
        }
        let since = Cal.gap(lastChange(p, log), now)
        if since >= 3 {
            let add = p.salt > 0 ? "換えた水のぶん、塩 \(Dosing.g(Dosing.salt(liters: p.liters / 3, percent: p.salt)))" : ""
            let med = p.dose > 0 ? "\(add.isEmpty ? "" : "・")薬 \(Dosing.amount(Dosing.medicine(liters: p.liters / 3, per10L: p.dose), p.unit))" : ""
            let tail = add.isEmpty && med.isEmpty ? "" : "（\(add)\(med)を足す）"
            out.append(Alert(.caution, "\(fishName)の治療水を換えて\(since)日", "1/3ほど換えましょう\(tail)。"))
        }
        if let heat = p.heat, let t = log.last(where: { $0.temp != nil }), Cal.gap(t.day, now) <= 1, let v = t.temp {
            if v < heat - 1.5 {
                out.append(Alert(.caution, "水温 \(Temp.text(v))・目標より低め", "ヒーターで1日1〜2℃ずつ \(Temp.text(heat)) まで上げます。"))
            } else if v > 31 {
                out.append(Alert(.caution, "水温 \(Temp.text(v))・高すぎ", "30℃をこえると酸素が足りなくなります。エアレーションを強めに。"))
            }
        }
        if trend(log) == .improving, d >= p.illness.days {
            out.append(Alert(.note, "\(fishName)・もどしの準備", "よくなってきたら、毎日1/3ずつ真水に換えて塩を抜いてから元の水槽へ。"))
        } else if d > p.illness.days * 2 {
            out.append(Alert(.caution, "\(fishName)の治療が\(d)日目", "目安（\(p.illness.days)日）より長引いています。方法を変えるか、相談を考えましょう。"))
        }
        if p.fasting, d >= 4, d <= 6 {
            out.append(Alert(.note, "絶食\(d)日目", "落ちついてきたら、ふだんの1/3ほどから少しずつえさを再開。"))
        }
        if !checkedToday(log, now: now) {
            out.append(Alert(.note, "\(fishName)・治療\(d)日目", "きょうの水温と様子を記録しましょう。"))
        }
        return out
    }
}

/// 水槽の水換え。
enum Water {
    static func overdue(last: Date?, every: Int, now: Date) -> Int? {
        guard let last else { return nil }
        let g = Cal.gap(last, now)
        return g > every ? g : nil
    }

    static func alert(title: String, last: Date?, every: Int, now: Date) -> Alert? {
        guard let g = overdue(last: last, every: every, now: now) else { return nil }
        let tone: Alert.Tone = g >= every * 2 ? .caution : .note
        return Alert(tone, "\(title)の水換えから\(g)日", "目安は\(every)日ごと。金魚の病気は水の汚れから始まることが多いです。")
    }
}

/// ようすから考えられる病気。
enum Suspect {
    static func illnesses(_ s: [Symptom]) -> [Illness] {
        var out: [Illness] = []
        for x in s { if let i = x.suspect, !out.contains(i) { out.append(i) } }
        return out
    }

    static func advice(_ s: [Symptom], round: Bool) -> String {
        if s.contains(.gasping) { return "水面でパクパクは酸素不足や水質悪化のサイン。まず水換えとエアレーションを。" }
        if illnesses(s).isEmpty {
            return "はっきりした病気のサインはありません。水換えと水温の確認をして、つづくようなら0.5%の塩水浴で様子を見ても。"
        }
        if s.contains(.upsideDown), round { return "体が丸い品種は転覆しやすいので、えさを少なめ・沈むものにして、水温を少し高めに。" }
        return "早めに隔離して治療を始めると治りやすくなります。"
    }
}

/// 治療のふりかえり。
enum History {
    struct Row: Equatable {
        var illness: Illness
        var count: Int
        var cured: Int
        var meanDays: Int?
    }

    static func rows(_ plans: [(CurePlan, Outcome?)]) -> [Row] {
        Illness.allCases.compactMap { i in
            let mine = plans.filter { $0.0.illness == i }
            guard !mine.isEmpty else { return nil }
            let done = mine.compactMap { p, _ in p.end.map { Cal.gap(p.start, $0) + 1 } }
            let mean = done.isEmpty ? nil : Int((Double(done.reduce(0, +)) / Double(done.count)).rounded())
            return Row(illness: i, count: mine.count, cured: mine.filter { $0.1 == .cured || $0.1 == .eased }.count, meanDays: mean)
        }
    }
}

enum Temp {
    static func text(_ v: Double) -> String { "\(v.formatted(.number.precision(.fractionLength(0...1))))℃" }
}
