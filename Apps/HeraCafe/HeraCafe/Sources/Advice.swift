import Foundation

struct Advice: Equatable, Identifiable {
    enum Tone { case care, slow, nice }
    var id: String
    var tone: Tone
    var title: String
    var text: String

    static func make(_ b: Book, today: Int) -> [Advice] {
        var out: [Advice] = []
        let total = b.total(today)
        if total > b.ceiling {
            out.append(.init(id: "ceiling", tone: .care, title: "きょうは \(b.ceiling)mg をこえました",
                             text: b.expecting ? "妊娠中・授乳中は1日200mgまでがめやすとされています。心配なときは、かかりつけの医師に相談してください。"
                                               : "健康な大人でも1日400mgまでがめやすとされています。動悸・ふるえ・吐き気があるときは、受診してください。"))
        }

        let aches = (0..<10).filter { (b.notes[today - $0]?.level(.headache) ?? 0) >= 2 }
        if aches.count >= 7 {
            out.append(.init(id: "doctor", tone: .care, title: "つらい頭痛がつづいています",
                             text: "この10日で\(aches.count)日あります。減らしたことだけが原因とはかぎりません。医師に相談してください。"))
        } else if aches.filter({ $0 < 3 }).count >= 2, b.stairs?.step(on: today)?.until != nil {
            out.append(.init(id: "stay", tone: .slow, title: "この段で、もう1週休みませんか？",
                             text: "減らしたときの頭痛は、2〜9日ほどで落ちつくことが多いとされています。つらい間は「階段」で同じ量をつづけられます。"))
        }

        if let s = b.stairs?.step(on: today - 1), s.limit >= 100, b.stairs!.start < today,
           b.kept(today - 1), b.total(today - 1) * 2 < s.limit {
            out.append(.init(id: "fast", tone: .slow, title: "きのうは、減らしすぎかもしれません",
                             text: "急に減らすと頭痛や眠気が出やすくなります。きょうの \(b.stairs?.step(on: today)?.limit ?? s.limit)mg までは飲んで大丈夫です。"))
        }

        if let s = b.stairs?.step(on: today), s.from == today, s.id > 0 {
            out.append(.init(id: "down", tone: .nice, title: "きょうから次の段です", text: "1日 \(s.limit)mg まで。1杯を小さくするか、デカフェにかえるのが楽です。"))
        }
        return out
    }
}

/// 遅い時間に飲んだ日と、そうでない日の、次の日に記録した「ゆうべの眠り」。
struct LateSleep: Equatable {
    var late: Double
    var early: Double
    var lateDays: Int
    var earlyDays: Int

    init?(_ b: Book, today: Int, days: Int = 60) {
        var a: [Int] = [], c: [Int] = []
        for d in (today - days)..<today where b.kept(d) {
            guard let n = b.notes[d + 1]?.night else { continue }
            if b.sips.contains(where: { $0.day == d && $0.minute > b.cutoff && $0.mg >= 20 }) { a.append(n) } else { c.append(n) }
        }
        guard a.count >= 3, c.count >= 3 else { return nil }
        late = Double(a.reduce(0, +)) / Double(a.count)
        early = Double(c.reduce(0, +)) / Double(c.count)
        lateDays = a.count
        earlyDays = c.count
    }
}
