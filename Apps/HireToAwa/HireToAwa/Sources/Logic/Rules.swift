import Foundation

/// 気づき1件。
struct Notice: Equatable, Identifiable {
    enum Weight: Int, Comparable {
        case tip, caution, alert
        static func < (a: Weight, b: Weight) -> Bool { a.rawValue < b.rawValue }
    }

    var weight: Weight
    var head: String
    var detail: String
    var id: String { head }

    init(_ weight: Weight, _ head: String, _ detail: String) {
        self.weight = weight
        self.head = head
        self.detail = detail
    }
}

/// 水換え。容器が小さいほど水がすぐ汚れるので、間隔を短く。
enum Exchange {
    static func interval(liters: Double) -> Int {
        if liters <= 1 { return 2 }
        if liters <= 3 { return 4 }
        if liters <= 10 { return 7 }
        return 10
    }

    /// 次の水換えの日（記録がなければきょう）。
    static func due(_ all: [ChangeNote], liters: Double, now: Date) -> Date {
        guard let last = all.last else { return Cal.start(now) }
        return Cal.start(Cal.add(interval(liters: liters), last.at))
    }

    static func notices(_ all: [ChangeNote], liters: Double, now: Date) -> [Notice] {
        guard let last = all.last else { return [] }
        var out: [Notice] = []
        let late = Cal.gap(due(all, liters: liters, now: now), now)
        let every = interval(liters: liters)
        if late >= every {
            out.append(Notice(.alert, "水換えから\(Cal.gap(last.at, now))日", "\(Fmt.liters(liters))の容器は\(every)日ごとが目安です。汚れた水は尾ぐされの原因になります。"))
        } else if late >= 1 {
            out.append(Notice(.caution, "水換えが\(late)日おくれています", "\(Fmt.liters(liters))の容器は\(every)日ごとが目安です。"))
        }
        if !last.conditioner {
            out.append(Notice(.caution, "前回はカルキ抜きなし", "水道水の塩素はエラやヒレを傷めます。次はカルキ抜きを入れましょう。"))
        }
        if liters >= 5, all.suffix(2).count == 2, all.suffix(2).allSatisfy({ $0.portion == .all }) {
            out.append(Notice(.tip, "全換えがつづいています", "大きめの容器は1/3〜半分ずつかえると、水質の変化がゆるやかです。"))
        }
        return out
    }
}

/// 水温。ベタはヒーターで 25〜28℃ に保つ。
enum Heat {
    static let range: ClosedRange<Double> = 25...28

    static func notices(_ all: [HeatNote], heater: Bool, now: Date) -> [Notice] {
        guard let t = all.last, Cal.gap(t.at, now) <= 2 else { return [] }
        var out: [Notice] = []
        let c = t.celsius
        if c < 22 {
            out.append(Notice(.alert, "水温 \(Fmt.c(c))・冷たすぎ", "ベタは寒さに弱い魚です。\(heater ? "ヒーターがはたらいているか確かめて。" : "ヒーターを入れて 25〜28℃ に。")"))
        } else if c < range.lowerBound {
            out.append(Notice(.caution, "水温 \(Fmt.c(c))・低め", "ヒレをたたんだり、白点病になりやすくなります。目安は 25〜28℃。"))
        } else if c > 31 {
            out.append(Notice(.alert, "水温 \(Fmt.c(c))・熱すぎ", "水の中の酸素が減ります。直射日光やヒーターの設定を見直して。"))
        } else if c > range.upperBound + 1 {
            out.append(Notice(.caution, "水温 \(Fmt.c(c))・高め", "目安は 25〜28℃。夏は部屋の温度にも気をつけましょう。"))
        }
        if let prev = all.dropLast().last(where: { t.at.timeIntervalSince($0.at) <= 36 * 3600 }), abs(prev.celsius - c) >= 2 {
            out.append(Notice(.caution, "水温が\(Fmt.c(abs(prev.celsius - c)))動きました", "急な変化はベタの負担になります。水換えの水も同じくらいの温度に合わせて。"))
        }
        return out
    }
}

/// ヒレ・からだ・泳ぎかた。直近2日のチェックを見る。
enum Condition {
    static func notices(_ all: [LookNote], longFin: Bool, now: Date) -> [Notice] {
        let recent = all.filter { Cal.gap($0.day, now) <= 2 }
        guard let c = recent.last else { return [] }
        var out: [Notice] = []
        switch c.fin {
        case .melting:
            out.append(Notice(.alert, "ヒレがとけて短い", "尾ぐされ病が進んでいるかも。水換えを毎日にして、アクアショップや魚を診られる病院に相談を。"))
        case .frayed:
            out.append(Notice(.caution, "ヒレのふちが白い", "尾ぐされ病のはじまりのことがあります。水換えを早めにして、ふちの白さが広がらないか見ましょう。"))
        case .clamped where recent.filter({ $0.fin == .clamped }).count >= 2:
            out.append(Notice(.caution, "ヒレをたたんだまま", "寒い・水が汚れている・具合が悪いときのサインです。水温と水換えを見直して。"))
        case .bitten:
            out.append(Notice(.tip, "ヒレにかじった跡", "自分でかじることがあります。\(longFin ? "長いヒレは重く、ストレスになりがち。" : "")退屈・明るすぎ・狭さを見直してみて。"))
        default: break
        }
        switch c.skin {
        case .pinecone:
            out.append(Notice(.alert, "うろこが立っている", "松かさ病のサインです。早めに専門の人に相談しましょう。"))
        case .spots:
            out.append(Notice(.caution, "からだに白い点", "白点病かも。水温を 28℃ くらいに上げて、水換えをしながら様子を見て。"))
        case .bloated:
            out.append(Notice(.caution, "おなかがはっている", "便秘のことが多いです。1日ごはんを休んで（絶食日）、量を見直しましょう。"))
        case .pale:
            out.append(Notice(.tip, "色があせている", "ストレスや水温の低さで色があせます。"))
        default: break
        }
        if c.swim == .gasping {
            out.append(Notice(.caution, "水面でぱくぱく", "水が汚れているか、水温が高すぎるかも。水換えをしましょう。"))
        } else if c.swim == .bottom, recent.filter({ $0.swim == .bottom }).count >= 2 {
            out.append(Notice(.tip, "底でじっとしがち", "休んでいるだけのこともありますが、水温と食欲もいっしょに見て。"))
        }
        return out
    }
}

/// ごはん。1回2〜3粒を1日1〜2回、週に1日は絶食日。
enum Feeding {
    static let perDay = 6
    static let fastEvery = 7

    static func pieces(on day: Date, _ all: [MealNote]) -> Int {
        all.filter { Cal.sameDay($0.at, day) && $0.food != .fast }.map(\.pieces).reduce(0, +)
    }

    static func nextFast(_ all: [MealNote], now: Date) -> Date? {
        guard let first = all.first else { return nil }
        let base = all.last(where: { $0.food == .fast })?.at ?? first.at
        let d = Cal.start(Cal.add(fastEvery, base))
        return max(d, Cal.start(now))
    }

    static func notices(_ all: [MealNote], now: Date) -> [Notice] {
        guard !all.isEmpty else { return [] }
        var out: [Notice] = []
        let y = pieces(on: Cal.add(-1, now), all)
        if y > perDay + 2 {
            out.append(Notice(.caution, "きのうは\(y)粒", "ベタの胃は目と同じくらいの大きさ。1回2〜3粒を1日1〜2回が目安です。"))
        }
        let span = Cal.gap(all[0].at, now)
        let lastFast = all.last { $0.food == .fast }
        if span >= fastEvery, lastFast.map({ Cal.gap($0.at, now) >= fastEvery }) ?? true {
            out.append(Notice(.tip, lastFast.map { "絶食日から\(Cal.gap($0.at, now))日" } ?? "まだ絶食日がありません", "週に1日ごはんを休むと、便秘や消化不良をふせげます。"))
        }
        let fed = all.filter { $0.food != .fast }.suffix(3)
        if fed.count == 3, fed.filter(\.leftover).count >= 2 {
            out.append(Notice(.caution, "食べ残しがつづく", "残りは水を汚すのですくいましょう。食欲がないときは水温を確かめて。"))
        }
        return out
    }
}

/// フレアリング（鏡で見せてヒレを広げる運動）。1回5分まで・週に何回か。
enum Flaring {
    static func daysSince(_ all: [FlareNote], now: Date) -> Int? { all.last.map { Cal.gap($0.at, now) } }

    static func notices(_ all: [FlareNote], sex: Sex, now: Date) -> [Notice] {
        var out: [Notice] = []
        let today = all.filter { Cal.sameDay($0.at, now) }.map(\.minutes).reduce(0, +)
        if today > 10 {
            out.append(Notice(.tip, "きょうのフレアリング\(today)分", "やりすぎると疲れてしまいます。1回5分までにしましょう。"))
        }
        if sex != .female, let d = daysSince(all, now: now), d >= 7 {
            out.append(Notice(.tip, "フレアリングから\(d)日", "ときどき鏡を見せると、ヒレがくっつくのをふせぎ、いい運動になります。"))
        }
        return out
    }
}

enum Fmt {
    static func c(_ v: Double) -> String { "\(v.formatted(.number.precision(.fractionLength(0...1))))℃" }
    static func liters(_ v: Double) -> String { "\(v.formatted(.number.precision(.fractionLength(0...1))))L" }

    static func num(_ s: String) -> Double? {
        let half = s.applyingTransform(.fullwidthToHalfwidth, reverse: false) ?? s
        return Double(half.trimmingCharacters(in: .whitespaces))
    }

    static func date(_ d: Date) -> String { d.formatted(.dateTime.month().day().weekday(.short)) }
    static func clock(_ d: Date) -> String { d.formatted(.dateTime.hour(.twoDigits(amPM: .omitted)).minute(.twoDigits)) }

    static func since(_ d: Date, now: Date = Date()) -> String {
        switch Cal.gap(d, now) {
        case 0: "きょう"
        case 1: "きのう"
        case let n: "\(n)日前"
        }
    }

    static func until(_ d: Date, now: Date = Date()) -> String {
        switch Cal.gap(now, d) {
        case ..<0: "\(-Cal.gap(now, d))日おくれ"
        case 0: "きょう"
        case 1: "あした"
        case let n: "\(n)日後"
        }
    }
}

/// 1匹ぶんの気づき（強い順・同じ強さは書いた順）。
enum Digest {
    static func notices(_ b: Betta, now: Date) -> [Notice] {
        let all = Condition.notices(b.lookNotes, longFin: b.strain.longFin, now: now)
            + Heat.notices(b.heatNotes, heater: b.heater, now: now)
            + Exchange.notices(b.changeNotes, liters: b.liters, now: now)
            + Feeding.notices(b.mealNotes, now: now)
            + Flaring.notices(b.flareNotes, sex: b.sex, now: now)
        return all.enumerated().sorted {
            $0.element.weight != $1.element.weight ? $0.element.weight > $1.element.weight : $0.offset < $1.offset
        }.map(\.element)
    }
}
