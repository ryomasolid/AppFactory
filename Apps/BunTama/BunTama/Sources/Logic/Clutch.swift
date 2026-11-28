import Foundation

/// 卵をひと続き（クラッチ）にまとめて、産みすぎ・殻の弱い卵・抱卵の日数を見る。
/// 文鳥はふつう1日おき〜毎日1個ずつ、4〜6個ほど産む。
enum Clutch {
    /// 前の卵からこれより空いたら、別のひと続きとみなす。
    static let gapDays = 4
    /// 1回のひと続きで多いとみなす数。
    static let many = 7
    static let tooMany = 9
    /// 1年（365日）で多いとみなす卵の数。
    static let yearMany = 15
    static let yearTooMany = 25
    /// 抱卵がこの日数をこえたら、無精卵なら下げる目安（有精卵のふ化は16〜17日ごろ）。
    static let sitDays = 21

    struct Run: Equatable {
        var eggs: [Laying]
        var first: Date { eggs.first!.at }
        var last: Date { eggs.last!.at }
        var weak: Int { eggs.filter { $0.shell.weak }.count }
    }

    static func runs(_ all: [Laying]) -> [Run] {
        var out: [Run] = []
        for e in all.sorted(by: { $0.at < $1.at }) {
            if let last = out.last, Days.between(last.last, e.at) <= gapDays {
                out[out.count - 1].eggs.append(e)
            } else {
                out.append(Run(eggs: [e]))
            }
        }
        return out
    }

    /// いま産んでいる途中のひと続き（最後の卵から4日以内）。
    static func current(_ all: [Laying], now: Date) -> Run? {
        guard let r = runs(all).last, Days.between(r.last, now) <= gapDays else { return nil }
        return r
    }

    struct Year: Equatable {
        var eggs: Int
        var runs: Int
        var weak: Int
    }

    static func year(_ all: [Laying], now: Date) -> Year {
        let since = Days.add(-365, to: now)
        let recent = all.filter { $0.at > since && $0.at <= now }
        return Year(eggs: recent.count, runs: runs(recent).count, weak: recent.filter { $0.shell.weak }.count)
    }

    /// 開いている抱卵の日数（1日目から）。
    static func sitting(_ spans: [SitSpan], now: Date) -> Int? {
        guard let open = spans.last(where: { $0.until == nil }) else { return nil }
        return Days.between(open.from, now) + 1
    }

    static func notices(_ all: [Laying], sits: [SitSpan], now: Date) -> [Notice] {
        var out: [Notice] = []
        if let run = current(all, now: now) {
            let n = run.eggs.count
            let since = Days.between(run.last, now)
            if n >= tooMany {
                out.append(Notice(.urgent, "ひと続きで\(n)個目", "産みつづけると体の負担が大きくなります。鳥を診られる病院で、発情をおさえる相談を。", "exclamationmark.triangle.fill"))
            } else if n >= many {
                out.append(Notice(.watch, "ひと続きで\(n)個目・多め", "文鳥はふつう4〜6個ほど。明るい時間を短くして、巣を外すと止まりやすくなります。", "eye.fill"))
            } else {
                let when = since == 0 ? "きょう" : "\(since)日前"
                out.append(Notice(.info, "産卵中（\(n)個目は\(when)）", "部屋をあたたかく（25〜28℃）。ボレー粉・カトルボーンでカルシウムを。", "circle.dotted"))
            }
            if run.weak >= 2 {
                out.append(Notice(.urgent, "殻の弱い卵が\(run.weak)個", "カルシウムが足りないと卵詰まりの原因に。早めに病院で相談を。", "exclamationmark.triangle.fill"))
            } else if run.weak == 1 {
                out.append(Notice(.watch, "殻のやわらかい卵があった", "ボレー粉・カトルボーン・青菜でカルシウムを足しましょう。", "eye.fill"))
            }
        }
        let y = year(all, now: now)
        if y.eggs >= yearTooMany {
            out.append(Notice(.urgent, "この1年で\(y.eggs)個", "産みすぎです。発情をおさえる方法を病院で相談しましょう。", "exclamationmark.triangle.fill"))
        } else if y.eggs >= yearMany || y.runs >= 3 {
            out.append(Notice(.watch, "この1年で\(y.eggs)個（\(y.runs)回）", "1年に1〜2回までがからだにやさしい目安です。", "eye.fill"))
        }
        if let d = sitting(sits, now: now) {
            if d > sitDays {
                out.append(Notice(.info, "抱卵\(d)日目", "無精卵なら、そろそろ卵を下げても。急に全部とると、また産むことがあります。", "hands.and.sparkles"))
            } else {
                out.append(Notice(.info, "抱卵\(d)日目", "有精卵なら16〜17日ごろにかえります。無精卵は抱かせたままでも、そのうちあきます。", "hands.and.sparkles"))
            }
        }
        return out
    }
}
