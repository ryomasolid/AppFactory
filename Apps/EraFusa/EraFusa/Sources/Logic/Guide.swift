import Foundation

/// 気づき1件。
struct Hint: Equatable, Identifiable {
    enum Level: Int, Comparable {
        case note, watch, urgent
        static func < (a: Level, b: Level) -> Bool { a.rawValue < b.rawValue }
    }

    var level: Level
    var title: String
    var body: String
    var id: String { title }

    init(_ level: Level, _ title: String, _ body: String) {
        self.level = level
        self.title = title
        self.body = body
    }
}

/// 水温。ウーパールーパーは冷たい水の生きもの。夏の暑さがいちばんの敵。
enum Temp {
    static let comfy: ClosedRange<Double> = 15...20
    static let hot = 22.0

    static func hints(_ all: [TempPoint], cooler: Bool, now: Date) -> [Hint] {
        guard let t = all.last, Day.between(t.at, now) <= 2 else { return [] }
        var out: [Hint] = []
        let c = t.celsius
        if c >= 25 {
            out.append(Hint(.urgent, "水温 \(Show.c(c))・危ない暑さ", "25℃をこえると弱ってしまいます。\(cooler ? "冷却ファンやクーラーがはたらいているか確かめて。" : "冷却ファン・凍らせたペットボトル・エアコンで水温を下げましょう。")"))
        } else if c > hot {
            out.append(Hint(.watch, "水温 \(Show.c(c))・高め", "目安は 15〜20℃。高い水温がつづくと食欲が落ち、エラが縮みます。"))
        } else if c < 5 {
            out.append(Hint(.urgent, "水温 \(Show.c(c))・冷たすぎ", "凍るほどの冷たさは危険です。水槽を暖かい部屋に移しましょう。"))
        } else if c < 10 {
            out.append(Hint(.note, "水温 \(Show.c(c))・冬の水温", "10℃を下まわると動きも食欲もゆっくりに。ごはんは少なめ・間隔はあけめで大丈夫です。"))
        }
        let window = all.filter { Day.between($0.at, now) < 5 }
        let hotDays = Set(window.filter { $0.celsius > hot }.map { Day.top($0.at) }).count
        if hotDays >= 3 {
            out.append(Hint(.watch, "5日のうち\(hotDays)日が\(Show.c(hot))超え", cooler ? "暑い日がつづいています。水換えの水も冷やしてから入れましょう。" : "夏の対策を。冷却ファンは水面に風を当てると2〜4℃下がります。"))
        }
        if let prev = all.dropLast().last(where: { t.at.timeIntervalSince($0.at) <= 24 * 3600 }), abs(prev.celsius - c) >= 3 {
            out.append(Hint(.watch, "1日で水温が\(Show.c(abs(prev.celsius - c)))動いた", "急な変化はエラと皮ふの負担になります。直射日光や置き場所を見直して。"))
        }
        return out
    }
}

/// ごはん。全長で間隔が変わる（ちびは毎日・わかものは2日・おとなは3日に1回）。
enum Meals {
    /// 次にごはんをあげる日。食べなかったときは次の日にもう一度。
    static func next(_ all: [FeedPoint], stage: Stage, now: Date) -> Date {
        guard let last = all.last else { return Day.top(now) }
        let d = Day.top(Day.shift(last.ate ? stage.every : 1, last.at))
        return max(d, Day.top(now))
    }

    static func daysSinceAte(_ all: [FeedPoint], now: Date) -> Int? {
        all.last(where: \.ate).map { Day.between($0.at, now) }
    }

    static func hints(_ all: [FeedPoint], stage: Stage, floor: Floor, latest: TempPoint?, now: Date) -> [Hint] {
        guard !all.isEmpty else { return [] }
        var out: [Hint] = []
        let recent = all.suffix(3)
        if recent.count >= 2, recent.filter({ !$0.ate }).count >= 2 {
            let why: String
            if let t = latest, t.celsius > Temp.hot, Day.between(t.at, now) <= 2 {
                why = "水温が\(Show.c(t.celsius))と高めです。暑いと食欲が落ちます。"
            } else if floor == .gravel {
                why = "砂利を飲みこんでいないか、おなかのふくらみも見てあげて。"
            } else {
                why = "水温と水換えを見直して、1〜2日あけてからまたあげてみて。"
            }
            out.append(Hint(.watch, "食べない日がつづく", why))
        }
        let span = Day.between(all[0].at, now)
        let since = daysSinceAte(all, now: now) ?? span
        if since >= 14 {
            out.append(Hint(.urgent, "\(since)日食べていません", "長い拒食は体力を落とします。両生類を診られる動物病院に相談しましょう。"))
        } else if since >= max(7, stage.every * 3) {
            out.append(Hint(.watch, "最後に食べてから\(since)日", "\(stage.label)の目安は\(stage.every == 1 ? "毎日" : "\(stage.every)日に1回")です。"))
        }
        if stage == .adult {
            let eaten = Set(all.filter { $0.ate && Day.between($0.at, now) <= 1 }.map { Day.top($0.at) })
            if eaten.count >= 2 {
                out.append(Hint(.note, "2日つづけてごはん", "おとなは2〜3日に1回で足ります。あげすぎは肥満と水の汚れのもとです。"))
            }
        }
        return out
    }
}

/// 水換え（週1回・1/3ずつ）と、毎日のフン取り。
enum Water {
    static let every = 7

    static func next(_ all: [RefillPoint], now: Date) -> Date {
        guard let last = all.last else { return Day.top(now) }
        return Day.top(Day.shift(every, last.at))
    }

    static func hints(_ refills: [RefillPoint], scoops: [Date], feeds: [FeedPoint], now: Date) -> [Hint] {
        var out: [Hint] = []
        if let last = refills.last {
            let late = Day.between(last.at, now) - every
            if late >= every {
                out.append(Hint(.urgent, "水換えから\(Day.between(last.at, now))日", "フンの多い生きものなので、水がすぐ汚れます。週に1回、1/3ずつかえましょう。"))
            } else if late >= 1 {
                out.append(Hint(.watch, "水換えが\(late)日おくれています", "週に1回が目安です。"))
            }
            if refills.suffix(2).count == 2, refills.suffix(2).allSatisfy({ $0.share == .whole }) {
                out.append(Hint(.note, "全換えがつづいています", "水がいっきに変わると負担になります。1/3〜半分ずつにしましょう。"))
            }
        }
        let fedLately = feeds.contains { $0.ate && Day.between($0.at, now) <= 3 }
        let why = "フンと食べ残しはアンモニアのもと。スポイトでこまめに取ると、水換えの間も水がきれいです。"
        if fedLately {
            if let d = scoops.last.map({ Day.between($0, now) }), d >= 3 {
                out.append(Hint(.note, "フン取りから\(d)日", why))
            } else if scoops.isEmpty, feeds.count >= 3 {
                out.append(Hint(.note, "フン取りの記録がありません", why))
            }
        }
        return out
    }
}

/// エラ・からだ・ようす。直近2日のチェックを見る。
enum Looks {
    static func hints(_ all: [CheckPoint], floor: Floor, now: Date) -> [Hint] {
        let recent = all.filter { Day.between($0.day, now) <= 2 }
        guard let c = recent.last else { return [] }
        var out: [Hint] = []
        switch c.gill {
        case .fuzz:
            out.append(Hint(.urgent, "エラに白いわた", "水カビ病のサインかもしれません。水換えをして、両生類を診られる動物病院に相談を。"))
        case .thin:
            out.append(Hint(.watch, "エラが細く縮んでいる", recent.filter { $0.gill == .thin }.count >= 2 ? "2日つづいています。水質の悪化か水温の高さを疑って、水換えを。" : "水がよごれている・水温が高いときに縮みます。水温を確かめて。"))
        case .curled:
            out.append(Hint(.watch, "エラが前に曲がっている", "水流が強すぎるか、水質がよくないサインです。フィルターの水流を弱めてみて。"))
        default: break
        }
        switch c.hide {
        case .haze:
            out.append(Hint(.urgent, "からだに白いもや", "水カビや皮ふの病気のはじまりかも。水換えをして、早めに相談しましょう。"))
        case .red:
            out.append(Hint(.urgent, "赤みがある", "足やおなかの赤みは細菌の病気のことがあります。水温を下げて水換えをし、動物病院に相談を。"))
        case .floating:
            out.append(Hint(.watch, "おしりが浮く", floor == .gravel ? "砂利を飲みこんで、おなかにガスがたまっているかも。何日もつづくなら相談を。" : "空気を飲んだり便秘のときに浮きます。1〜2日ごはんを休んで様子を見て。"))
        case .scratch:
            out.append(Hint(.note, "傷や指の欠け", "ウーパールーパーは指やエラが生えなおします。水をきれいに保って見守りましょう。"))
        default: break
        }
        switch c.move {
        case .still:
            out.append(Hint(.watch, "ぐったりしている", "水温と水質を確かめて。エサを食べないときはいっしょに見てあげて。"))
        case .gulping:
            out.append(Hint(.watch, "よく水面に上がる", "水の中の酸素が足りないかも。エアレーションを入れるか、水温を下げましょう。"))
        case .restless:
            out.append(Hint(.note, "せわしなく泳ぐ", "水流が強い・明るすぎるときに落ち着かなくなります。"))
        default: break
        }
        return out
    }
}

/// 成長（全長）。
enum Growth {
    /// 30日あたりの伸び（cm）。2回以上測っていて、10日以上あいているとき。
    static func pace(_ all: [LengthPoint]) -> Double? {
        guard let a = all.first, let b = all.last else { return nil }
        let days = Day.between(a.at, b.at)
        guard all.count >= 2, days >= 10 else { return nil }
        return (b.cm - a.cm) / Double(days) * 30
    }

    static func hints(_ all: [LengthPoint], stage: Stage, now: Date) -> [Hint] {
        guard stage != .adult, let last = all.last else { return [] }
        let d = Day.between(last.at, now)
        guard d >= 30 else { return [] }
        return [Hint(.note, "全長を測って\(d)日", "\(stage.label)はぐんぐん育ちます。全長でごはんの間隔の目安が変わるので、月に1回は測りましょう。")]
    }
}

enum Show {
    static func c(_ v: Double) -> String { "\(v.formatted(.number.precision(.fractionLength(0...1))))℃" }
    static func cm(_ v: Double) -> String { "\(v.formatted(.number.precision(.fractionLength(0...1))))cm" }

    static func number(_ s: String) -> Double? {
        let half = s.applyingTransform(.fullwidthToHalfwidth, reverse: false) ?? s
        return Double(half.trimmingCharacters(in: .whitespaces))
    }

    static func day(_ d: Date) -> String { d.formatted(.dateTime.month().day().weekday(.short)) }
    static func time(_ d: Date) -> String { d.formatted(.dateTime.hour(.twoDigits(amPM: .omitted)).minute(.twoDigits)) }

    static func ago(_ d: Date, now: Date = Date()) -> String {
        switch Day.between(d, now) {
        case 0: "きょう"
        case 1: "きのう"
        case let n: "\(n)日前"
        }
    }

    static func ahead(_ d: Date, now: Date = Date()) -> String {
        switch Day.between(now, d) {
        case ..<0: "\(-Day.between(now, d))日おくれ"
        case 0: "きょう"
        case 1: "あした"
        case let n: "\(n)日後"
        }
    }
}

/// 1匹ぶんの気づき（強い順・同じ強さは書いた順）。
enum Summary {
    static func hints(_ u: Upa, now: Date) -> [Hint] {
        let temps = u.tempPoints
        let feeds = u.feedPoints
        let all = Looks.hints(u.checkPoints, floor: u.floor, now: now)
            + Temp.hints(temps, cooler: u.cooler, now: now)
            + Meals.hints(feeds, stage: u.stage, floor: u.floor, latest: temps.last, now: now)
            + Water.hints(u.refillPoints, scoops: u.scoopDays, feeds: feeds, now: now)
            + Growth.hints(u.lengthPoints, stage: u.stage, now: now)
        return all.enumerated().sorted {
            $0.element.level != $1.element.level ? $0.element.level > $1.element.level : $0.offset < $1.offset
        }.map(\.element)
    }
}
