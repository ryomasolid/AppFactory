import Foundation

/// 画面の上に出す「気になること」。
struct Sign: Identifiable, Equatable {
    enum Urgency: Int, Comparable {
        case note, care, vet
        static func < (a: Self, b: Self) -> Bool { a.rawValue < b.rawValue }
    }

    let urgency: Urgency
    let title: String
    let detail: String
    var id: String { title }
}

struct WeightPoint: Equatable {
    let day: Date
    let grams: Double
}

/// 体重：フェレットは秋冬にふえて春夏にへる。同じ「−5%」でも季節で意味がちがう。
enum SeasonalWeight {
    enum Phase {
        case gaining, slimming
        init(on date: Date) {
            let m = Calendar.current.component(.month, from: date)
            self = (3...8).contains(m) ? .slimming : .gaining
        }
        var label: String { self == .gaining ? "ふえやすい季節" : "へりやすい季節" }
        var symbol: String { self == .gaining ? "snowflake" : "sun.max.fill" }
    }

    /// 最新と、`about` 日前にいちばん近い記録（`window` の範囲）との差（%）。points は日付順。
    static func change(_ points: [WeightPoint], about: Int, window: ClosedRange<Int>) -> Double? {
        guard let last = points.last else { return nil }
        let base = points.dropLast()
            .filter { window.contains($0.day.dayCount(to: last.day)) && $0.grams > 0 }
            .min { abs($0.day.dayCount(to: last.day) - about) < abs($1.day.dayCount(to: last.day) - about) }
        return base.map { (last.grams - $0.grams) / $0.grams * 100 }
    }

    static func monthly(_ p: [WeightPoint]) -> Double? { change(p, about: 30, window: 21...45) }
    static func weekly(_ p: [WeightPoint]) -> Double? { change(p, about: 7, window: 5...10) }

    /// この1年の平均。半年以上にわたる記録があるときだけ。月ごとにならして、量った回数のかたよりをなくす。
    static func yearAverage(_ points: [WeightPoint], now: Date) -> Double? {
        let year = points.filter { (0...365).contains($0.day.dayCount(to: now)) }
        guard let a = year.first, let b = year.last, a.day.dayCount(to: b.day) >= 180 else { return nil }
        let months = Dictionary(grouping: year) { Calendar.current.dateComponents([.year, .month], from: $0.day) }
            .values.map { m in m.map(\.grams).reduce(0, +) / Double(m.count) }
        return months.reduce(0, +) / Double(months.count)
    }

    static func signs(_ points: [WeightPoint], now: Date) -> [Sign] {
        guard let last = points.last else { return [] }
        let age = last.day.dayCount(to: now)
        guard age <= 14 else {
            return age >= 30 ? [Sign(urgency: .note, title: "体重を量って\(age)日", detail: "月に2回くらい量ると、季節の増減と体調の変化を見分けやすくなります。")] : []
        }
        if let w = weekly(points), w <= -10 {
            return [Sign(urgency: .vet, title: "1週間で体重が\(Phrase.percent(w))へった", detail: "季節の変化にしては急です。食べ方やうんちもたしかめて、早めに病院に相談してください。")]
        }
        if let m = monthly(points) {
            if m <= -15 {
                return [Sign(urgency: .vet, title: "1か月で体重が\(Phrase.percent(m))へった", detail: "季節の変化にしては大きなへり方です。病院に相談してください。")]
            }
            let phase = Phase(on: last.day)
            if phase == .gaining, m <= -5 {
                return [Sign(urgency: .care, title: "ふえやすい季節に体重が\(Phrase.percent(m))へった", detail: "秋から冬は体重がふえやすい時期です。つづけてへるときは病院に相談してください。")]
            }
            if phase == .slimming, m <= -10 {
                return [Sign(urgency: .care, title: "1か月で体重が\(Phrase.percent(m))へった", detail: "春から夏はへりやすい時期ですが、少しペースが速めです。1週間後にもう一度量ってみてください。")]
            }
        }
        if let avg = yearAverage(points, now: now), last.grams < avg * 0.8 {
            return [Sign(urgency: .care, title: "この1年の平均より\(Phrase.percent((last.grams / avg - 1) * 100))軽い", detail: "季節の増減は、平均の上下2割くらいまでが多いとされています。食べ方をたしかめてください。")]
        }
        return []
    }
}

/// ふらつき：低血糖（インスリノーマなど）のサインになりやすい。
enum WobbleRule {
    struct Event: Equatable {
        let at: Date
        let signs: Set<WobbleSign>
    }

    static func signs(_ events: [Event], now: Date) -> [Sign] {
        let recent = events.filter { (0...14).contains($0.at.dayCount(to: now)) }
        guard !recent.isEmpty else { return [] }
        if recent.contains(where: { $0.signs.contains(.seizure) }) {
            return [Sign(urgency: .vet, title: "けいれん・意識がない記録がある", detail: "落ち着いて見えても、病院での検査が必要です。まだ受診していなければすぐに連絡してください。")]
        }
        if recent.count >= 2 {
            return [Sign(urgency: .vet, title: "2週間でふらつきが\(recent.count)回", detail: "低血糖などがかくれていることがあります。「からだ」の記録を見せて、病院に相談してください。")]
        }
        return [Sign(urgency: .care, title: "ふらつきの記録がある", detail: "一度でも低血糖のサインのことがあります。ごはんを切らさないようにして、病院に相談してください。")]
    }
}

/// 毛の地図：しっぽと腰から左右対称に広がる脱毛は、副腎の病気でよく見られる。
enum FurRule {
    struct Check: Equatable {
        let day: Date
        let map: FurMap
    }

    static func signs(_ checks: [Check], now: Date) -> [Sign] {
        guard let last = checks.last, last.day.dayCount(to: now) <= 60, last.map.extent > 0 else { return [] }
        let before = checks.last { $0.day.dayCount(to: last.day) >= 14 && $0.day.dayCount(to: last.day) <= 120 }
        if let before, last.map.extent >= before.map.extent + 2 {
            return [Sign(urgency: .care, title: "毛のうすい所が広がっている", detail: "\(before.day.short)とくらべて広がっています。副腎の病気でも見られるので、病院に相談してください。")]
        }
        if last.map[.tail] > 0, last.map[.rump] > 0 {
            return [Sign(urgency: .care, title: "しっぽと腰の毛がうすい", detail: "しっぽや腰からはじまる脱毛は、副腎の病気でよく見られます。病院に相談してください。")]
        }
        return [Sign(urgency: .note, title: "毛のうすい所がある", detail: "換毛のこともあります。2週間後にもう一度「毛の地図」をつけて、広がらないか見てください。")]
    }
}

/// その日のようす。今日ときのうだけを見る。
enum DayRule {
    struct Day: Equatable {
        var day: Date
        var meal: Meal?
        var poop: Poop?
        var pee: Pee?
        var energy: Energy?
        var gagging = false
    }

    static func signs(_ days: [Day], now: Date) -> [Sign] {
        let near = days.filter { (0...1).contains($0.day.dayCount(to: now)) }.sorted { $0.day < $1.day }
        guard let d = near.last else { return [] }
        var out: [Sign] = []
        let notEating = d.meal == .less || d.meal == .nothing
        // 飲みこんだ物が詰まると、食べない・吐く・便が出ないがそろう。
        let blocked = d.poop == .absent && (notEating || d.gagging)
        if blocked {
            out.append(Sign(urgency: .vet, title: "うんちが出ず、食欲もない・吐く", detail: "ゴムやスポンジ、毛玉が詰まっているおそれがあります。すぐに病院に連絡してください。"))
        }
        if d.energy == .limp {
            out.append(Sign(urgency: .vet, title: "ぐったりしている", detail: "低血糖や重い病気のことがあります。すぐに病院に連絡してください。"))
        }
        if d.pee == .strain {
            out.append(Sign(urgency: .vet, title: "おしっこが出にくい", detail: "とくに男の子は尿道がふさがることがあります。出ていないときは急いで病院へ。"))
        }
        if d.poop == .black {
            out.append(Sign(urgency: .vet, title: "黒いうんち", detail: "胃や腸からの出血のことがあります。写真を残して、早めに病院に相談してください。"))
        }
        if !blocked {
            if d.meal == .nothing {
                out.append(Sign(urgency: .vet, title: "ごはんを食べない", detail: "フェレットは食べない時間が長いと低血糖になりやすい動物です。早めに病院に相談してください。"))
            } else if near.count == 2, near.allSatisfy({ $0.meal == .less }) {
                out.append(Sign(urgency: .care, title: "食べる量が2日つづけて少ない", detail: "体重を量って、へっていないかたしかめてください。"))
            }
            if d.poop == .absent {
                out.append(Sign(urgency: .care, title: "うんちが出ていない", detail: "食欲や吐き気もたしかめてください。明日も出ないときは病院に相談を。"))
            } else if d.gagging {
                out.append(Sign(urgency: .care, title: "吐いた・口をしきりにかく", detail: "胃の病気や低血糖、飲みこんだ物のことがあります。くり返すときは病院に相談してください。"))
            }
        }
        if d.poop == .slimy {
            out.append(Sign(urgency: .care, title: "緑・ねばねばのうんち", detail: "腸の炎症などで見られます。つづくときや元気がないときは病院に相談してください。"))
        } else if near.count == 2, near.allSatisfy({ $0.poop == .soft }) {
            out.append(Sign(urgency: .care, title: "やわらかいうんちが2日つづく", detail: "フードを変えていないか、水を飲めているかたしかめてください。"))
        }
        return out
    }
}

/// 1匹ぶんをまとめて調べる。
enum Checkup {
    static func signs(pages: [DiaryPage], wobbles: [Wobble], now: Date = Date()) -> [Sign] {
        let sorted = pages.sorted { $0.day < $1.day }
        let all = DayRule.signs(sorted.map { DayRule.Day(day: $0.day, meal: $0.meal, poop: $0.poop, pee: $0.pee, energy: $0.energy, gagging: $0.gagging) }, now: now)
            + WobbleRule.signs(wobbles.map { WobbleRule.Event(at: $0.at, signs: $0.signs) }, now: now)
            + SeasonalWeight.signs(sorted.weights, now: now)
            + FurRule.signs(sorted.compactMap { p in p.fur.map { FurRule.Check(day: p.day, map: $0) } }, now: now)
        // 急ぎを上に。同じ重さなら元の順のまま。
        return all.enumerated().sorted { ($1.element.urgency, $0.offset) < ($0.element.urgency, $1.offset) }.map(\.element)
    }
}

extension Sequence where Element == DiaryPage {
    var weights: [WeightPoint] {
        compactMap { p in p.grams.map { WeightPoint(day: p.day, grams: $0) } }.sorted { $0.day < $1.day }
    }
}
