import Foundation

/// ふ化の見こみ。水温のめやすに、この水そうで実際にかかった日数のずれを足す。
struct Forecast: Equatable {
    var from: Date
    var to: Date
    /// 根拠（画面に出す）
    var why: String

    /// 22℃で28日。1℃あがるごとに2日はやく、下がるごとに2日おそい（21〜36日におさめる）。
    static func base(_ temp: Double) -> Double { min(36, max(21, 28 - 2 * (temp - 22))) }

    /// 抱卵中の平均水温。測っていなければ直前の値、それもなければ 22℃。
    static func temperature(_ b: Brood, _ t: Tank) -> Double {
        let end = b.ended ?? .distantFuture, all = t.series(.temp)
        let during = all.filter { $0.at >= Date.greg.startOfDay(for: b.found) && $0.at <= end }.map(\.value)
        return during.isEmpty ? all.last { $0.at < b.found }?.value ?? 22 : during.reduce(0, +) / Double(during.count)
    }

    /// これまでのふ化の、めやすとのずれ（日）。大きすぎる値にひっぱられないよう ±7日まで。
    static func habit(_ t: Tank) -> Double? {
        let gaps = t.broods.filter { $0.end == .hatched }.compactMap { b in b.days.map { Double($0) - base(temperature(b, t)) } }
        return gaps.isEmpty ? nil : min(7, max(-7, gaps.reduce(0, +) / Double(gaps.count)))
    }

    init(_ b: Brood, in t: Tank) {
        if let e = b.eyes {
            (from, to, why) = (e.adding(3), e.adding(5), "卵に目が見えてから 3〜5日")
            return
        }
        let temp = Self.temperature(b, t), h = Self.habit(t), days = Int((Self.base(temp) + (h ?? 0)).rounded())
        (from, to) = (b.found.adding(days - 3), b.found.adding(days + 3))
        why = "水温 \(temp.neat)℃のめやす" + (h == nil ? "" : "と、この水そうの記録") + "から"
    }

    func left(_ now: Date = Date()) -> Int { now.gap(to: from) }
    func state(_ now: Date = Date()) -> State { left(now) > 0 ? .waiting : now.gap(to: to) >= 0 ? .soon : .late }
    enum State { case waiting, soon, late }
}

struct Alarm: Identifiable, Equatable {
    var id: String
    var strong: Bool
    var title: String
    var detail: String
}

enum Patrol {
    static func check(_ t: Tank, now: Date = Date()) -> [Alarm] {
        var out: [Alarm] = []
        func fresh(_ g: Gauge) -> Double? { t.latest(g).flatMap { $0.at.gap(to: now) <= 3 ? $0.value : nil } }

        if let v = fresh(.temp) {
            let b = t.bands.temp
            if v >= b.hi + 1 { out.append(Alarm(id: "temp", strong: true, title: "水温が \(v.neat)℃あります", detail: "高い水温は酸欠や卵を落とす原因になります。ファンで少しずつ下げ、エアレーションを強めましょう。")) }
            else if b.side(v) != 0 { out.append(Alarm(id: "temp", strong: false, title: "水温が \(v.neat)℃", detail: "この水そうのめやすは \(b.lo.neat)〜\(b.hi.neat)℃です。急に変えず、ゆっくり合わせましょう。")) }
        }
        let odd = [Gauge.ph, .gh, .tds].compactMap { g in fresh(g).flatMap { v in let s = t.bands[keyPath: g.band].side(v); return s == 0 ? nil : "\(g.title) \(v.neat)（\(s > 0 ? "高め" : "低め")）" } }
        if !odd.isEmpty { out.append(Alarm(id: "water", strong: false, title: odd.joined(separator: "・"), detail: "めやすから外れています。元気なら急がず、少しずつの水換えで近づけましょう。")) }

        let jumps: [String] = [(Gauge.tds, 30.0), (.ph, 0.5), (.temp, 3)].compactMap { g, limit in
            let s = t.series(g)
            guard s.count > 1, let a = s.dropLast().last, let b = s.last, b.at.gap(to: now) <= 3, a.at.gap(to: b.at) <= 3, abs(b.value - a.value) >= limit - 0.0001 else { return nil }
            return "\(g.title) \(a.value.neat)→\(b.value.neat)"
        }
        if !jumps.isEmpty { out.append(Alarm(id: "jump", strong: false, title: "急にかわりました：" + jumps.joined(separator: "、"), detail: "急な変化は、脱皮の失敗につながることがあります。しばらく、そっと見守りましょう。")) }

        let week = t.entries.filter { $0.at.gap(to: now) < 7 && $0.at.gap(to: now) >= 0 }
        let lost = week.filter { $0.kind == .loss }.map(\.amount).reduce(0, +)
        if lost >= 3 {
            let plant = t.entries.contains { $0.kind == .plant && (0..<14).contains($0.at.gap(to: now)) }
            out.append(Alarm(id: "loss", strong: true, title: "7日で \(lost)匹 ☆になっています", detail: plant ? "さいきん入れた水草やものに、農薬や銅がついていなかったか たしかめてください。水質も測りましょう。" : "水質と水温を測り、薬・殺虫剤・新しく入れたものがなかったか ふりかえってみましょう。"))
        }
        for b in t.carrying {
            switch Forecast(b, in: t).state(now) {
            case .soon: out.append(Alarm(id: "brood-\(b.id)", strong: false, title: "\(b.name)、もうすぐふ化", detail: "稚エビが吸いこまれないよう、フィルターの吸い口にスポンジをつけておきましょう。"))
            case .late: out.append(Alarm(id: "brood-\(b.id)", strong: false, title: "\(b.name)は ふ化しましたか？", detail: "見こみの日をすぎました。「抱卵」で、ふ化か脱卵かを記録してください。"))
            case .waiting: break
            }
        }
        return out.sorted { $0.strong && !$1.strong }
    }
}
