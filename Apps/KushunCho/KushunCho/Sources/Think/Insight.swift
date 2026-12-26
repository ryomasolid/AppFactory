import Foundation

/// 生活のしかたで分けて、鼻の症状の平均をくらべる。
struct Compare: Equatable {
    var yes: Double
    var no: Double
    var yesDays: Int
    var noDays: Int

    /// どちらも 3 日以上あるときだけ。
    static func of(_ marks: [Mark], by flag: (Mark) -> Bool) -> Compare? {
        let m = marks.filter { $0.nose >= 0 }
        let a = m.filter(flag), b = m.filter { !flag($0) }
        guard a.count >= 3, b.count >= 3 else { return nil }
        func mean(_ x: [Mark]) -> Double { Double(x.reduce(0) { $0 + $1.nose }) / Double(x.count) }
        return Compare(yes: mean(a), no: mean(b), yesDays: a.count, noDays: b.count)
    }
}

enum Season {
    /// その年の春（1〜5月）に、症状が強くなりはじめた日。
    /// 1週間のうちに段階2以上が2日以上つづいて出た、最初の日。
    static func onset(_ marks: [Mark], year: Int) -> Int? {
        let bad = marks.filter { $0.key / 10000 == year && (1...5).contains($0.key / 100 % 100) && $0.nose >= 2 }
            .map(\.key).sorted()
        return zip(bad, bad.dropFirst()).first { Ymd.gap($0, $1) <= 6 }?.0
    }

    /// 次にむかえる「つらくなりはじめる日」。month/day は手で入れた時期。
    static func next(today: Int, marks: [Mark], manual: (month: Int, day: Int)?) -> Int? {
        let y = today / 10000
        let md: Int
        if let o = onset(marks, year: y - 1) {
            md = o % 10000
        } else if let manual {
            md = manual.month * 100 + manual.day
        } else {
            return nil
        }
        // 2/29 は 2/28 とみなす。
        let safe = md == 229 ? 228 : md
        let this = y * 10000 + safe
        return this >= today ? this : (y + 1) * 10000 + safe
    }
}

struct Hint: Identifiable, Equatable {
    enum Weight: Int { case strong, soft, info }
    var id: String
    var weight: Weight
    var title: String
    var body: String
}

struct RemedyFact {
    var id: String
    var name: String
    var daysLeft: Int?
    var constrictor = false
    var usedKeys: Set<Int> = []
}

enum Hints {
    static let onsetLead = 28

    static func all(today: Int, marks: [Mark], remedies: [RemedyFact], onset: Int?, hasVisit: Bool) -> [Hint] {
        var out: [Hint] = []
        let recent = marks.filter { $0.key <= today && Ymd.gap($0.key, today) <= 1 }

        if recent.contains(where: \.fever) || recent.contains(where: \.yellow) {
            out.append(Hint(id: "cold", weight: .strong, title: "かぜや副鼻腔炎のこともあります",
                            body: "熱や黄色っぽい鼻水は、花粉症ではあまり見られません。つづくときは耳鼻咽喉科や内科に相談してください。"))
        }

        let week = marks.filter { $0.key <= today && Ymd.gap($0.key, today) <= 6 }
        let hard = week.filter { $0.nose >= 3 || $0.trouble >= 3 }.count
        if hard >= 3 {
            out.append(Hint(id: "hard", weight: .strong, title: "強い症状が1週間に\(hard)日あります",
                            body: hasVisit ? "次の受診で「受診メモ」を見せて相談しましょう。つらいときは予定を早めても大丈夫です。"
                                           : "いまの薬や対策が合っていないのかもしれません。「受診メモ」を持って、耳鼻咽喉科に相談しましょう。"))
        }

        for r in remedies {
            if r.constrictor {
                let n = streak(r.usedKeys, until: today)
                if n >= 7 {
                    out.append(Hint(id: "constrictor-\(r.id)", weight: .strong, title: "\(r.name)を\(n)日つづけて使っています",
                                    body: "血管収縮剤の入った点鼻薬は、使いすぎるとかえって鼻がつまることがあります。説明書の使える日数を確かめて、薬剤師か医師に相談してください。"))
                }
            }
            if let d = r.daysLeft, d <= 7 {
                out.append(Hint(id: "stock-\(r.id)", weight: .soft, title: d == 0 ? "\(r.name)がなくなりそうです" : "\(r.name)はあと約\(d)日分です",
                                body: "切れる前に、受診や買い足しの予定を立てましょう。"))
            }
        }

        if let onset {
            let g = Ymd.gap(today, onset)
            if (0...onsetLead).contains(g) {
                out.append(Hint(id: "onset", weight: .info, title: "つらくなる時期まで あと\(g)日",
                                body: "前は\(onset / 100 % 100)月\(onset % 100)日ごろから症状が出ました。花粉症の薬は、飛びはじめの前後から使う方法があります。早めに医師や薬剤師に相談しましょう。"))
            }
        }
        return out.sorted { $0.weight.rawValue < $1.weight.rawValue }
    }

    /// きょう（まだなら きのう）までつづけて使った日数。
    static func streak(_ keys: Set<Int>, until today: Int) -> Int {
        var k = keys.contains(today) ? today : Ymd.add(today, -1)
        var n = 0
        while keys.contains(k) {
            n += 1
            k = Ymd.add(k, -1)
        }
        return n
    }
}

/// 受診のときに見せるまとめ。
struct Brief {
    struct Row: Identifiable {
        var id: String { title }
        var title: String
        /// 段階ごとの日数（0〜4）。
        var days: [Int]
        var labels: [String]
        var worst: String { days.lastIndex { $0 > 0 }.map { labels[$0] } ?? "記録なし" }
    }

    var from: Int
    var to: Int
    var filled: Int
    var rows: [Row]
    var hardDays: [Int]
    var memos: [(Int, String)]

    init(marks: [Mark], today: Int, days: Int) {
        from = Ymd.add(today, 1 - days)
        to = today
        let lower = from
        let m = marks.filter { $0.key >= lower && $0.key <= today && $0.filled }.sorted { $0.key < $1.key }
        filled = m.count
        func row(_ t: String, _ labels: [String], _ v: (Mark) -> Int) -> Row {
            Row(title: t, days: (0...4).map { b in m.filter { v($0) == b }.count }, labels: labels)
        }
        rows = [
            row("くしゃみ", Scale.times) { $0.sneeze },
            row("鼻をかんだ回数", Scale.times) { $0.blow },
            row("鼻づまり", Scale.stuffy) { $0.stuffy },
            row("目のかゆみ", Scale.eye) { $0.eye },
            row("生活への支障", Scale.trouble) { $0.trouble },
        ]
        hardDays = m.filter { $0.nose >= 3 || $0.trouble >= 3 }.map(\.key)
        memos = m.filter { !$0.memo.isEmpty }.map { ($0.key, $0.memo) }
    }
}
