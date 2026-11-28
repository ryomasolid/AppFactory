import Foundation

/// 気づき。
struct Hint: Equatable, Identifiable {
    enum Level: Int, Comparable {
        case info, watch, urgent
        static func < (a: Level, b: Level) -> Bool { a.rawValue < b.rawValue }
    }

    var level: Level
    var title: String
    var text: String
    var id: String { title }

    init(_ level: Level, _ title: String, _ text: String) {
        self.level = level
        self.title = title
        self.text = text
    }
}

/// 水分。カメレオンは容器の水を飲まず、葉についたしずくをなめて飲む。
enum Hydration {
    static func mistsOn(_ day: Date, _ all: [MistMark]) -> Int { all.filter { Day.same($0.at, day) }.count }

    static func daysSinceDrink(_ all: [MistMark], now: Date) -> Int? {
        all.last(where: \.sawDrinking).map { Day.count($0.at, now) }
    }

    static func hints(_ mists: [MistMark], checks: [CheckMark], target: Int, now: Date) -> [Hint] {
        var out: [Hint] = []
        if let c = checks.last(where: { Day.count($0.day, now) <= 2 }) {
            if c.urate == .orange {
                out.append(Hint(.urgent, "尿酸がオレンジ", "水が足りていないサインです。霧吹きを長め・回数多めに。続くときは爬虫類を診られる病院へ。"))
            } else if c.urate == .yellow {
                out.append(Hint(.watch, "尿酸がうすい黄色", "少し水が足りないかも。霧吹きの回数を1回ふやしてみましょう。"))
            }
            if c.eye == .sunken {
                out.append(Hint(.urgent, "目がくぼんでいる", "強い脱水のサインです。ドリッパーも使って、飲めているか見てあげて。急ぐときは病院へ。"))
            } else if c.eye == .closed {
                out.append(Hint(.watch, "日中も目を閉じがち", "体調をくずしているかも。温度・水・ごはんを見直しましょう。"))
            }
            if c.tone == .dark {
                out.append(Hint(.info, "体の色が暗い", "寒い・具合が悪い・ストレスのことがあります。ホットスポットの温度を確かめて。"))
            }
        }
        let yesterday = mistsOn(Day.shift(-1, now), mists)
        if !mists.isEmpty, yesterday < target - 1 {
            out.append(Hint(.watch, "きのうの霧吹きは\(yesterday)回", "目安は1日\(target)回。カメレオンは葉のしずくをなめて飲みます。"))
        }
        if let d = daysSinceDrink(mists, now: now), d >= 4 {
            out.append(Hint(.info, "飲むのを見てから\(d)日", "見ていないだけのことも多いです。尿酸の色と目のくぼみで確かめましょう。"))
        }
        return out
    }
}

/// 虫にまぶすサプリのローテーション。ふだんはカルシウム（D3なし）、D3 とビタミンは2週に1回ずつ。
enum Dusting {
    static let d3Every = 14
    static let vitaminEvery = 14

    static func daysSince(_ d: Dust, _ all: [FeedMark], now: Date) -> Int? {
        all.last { $0.dust == d }.map { Day.count($0.at, now) }
    }

    static func next(_ all: [FeedMark], now: Date) -> Dust {
        if (daysSince(.calciumD3, all, now: now) ?? .max) >= d3Every { return .calciumD3 }
        if (daysSince(.vitamin, all, now: now) ?? .max) >= vitaminEvery { return .vitamin }
        return .calcium
    }

    static func hints(_ all: [FeedMark], now: Date) -> [Hint] {
        var out: [Hint] = []
        let month = all.filter { Day.count($0.at, now) < 30 }
        let d3 = month.filter { $0.dust == .calciumD3 }.count
        let vit = month.filter { $0.dust == .vitamin }.count
        if d3 >= 3 {
            out.append(Hint(.watch, "30日でD3入りが\(d3)回", "D3はとりすぎると体に負担になります。紫外線ライトがあれば2週に1回ほどで十分です。"))
        }
        if vit >= 3 {
            out.append(Hint(.watch, "30日でビタミンが\(vit)回", "ビタミン剤は2週に1回ほどが目安。とりすぎにも気をつけましょう。"))
        }
        let last3 = all.suffix(3)
        if last3.count == 3, !last3.contains(where: { $0.dust == .calcium || $0.dust == .calciumD3 }) {
            out.append(Hint(.watch, "3回つづけてカルシウムなし", "カルシウムが足りないと、骨がやわらかくなる病気（くる病）の原因に。"))
        }
        return out
    }
}

/// ごはんの間隔（年齢で）。
enum Meals {
    static func interval(months: Int?) -> Int {
        guard let m = months else { return 2 }
        if m < 6 { return 1 }
        if m < 12 { return 2 }
        return 3
    }

    static func nextDay(_ all: [FeedMark], months: Int?, now: Date) -> Date {
        guard let last = all.last?.at else { return Calendar.current.startOfDay(for: now) }
        return Calendar.current.startOfDay(for: Day.shift(interval(months: months), last))
    }

    static func hints(_ all: [FeedMark], months: Int?, now: Date) -> [Hint] {
        guard let last = all.last else { return [] }
        let late = Day.count(nextDay(all, months: months, now: now), now)
        if late >= 2 {
            return [Hint(.info, "ごはんから\(Day.count(last.at, now))日", "目安は\(interval(months: months))日ごと。食べないときは温度と水を見直しましょう。")]
        }
        return []
    }
}

/// ケージの温度。
enum Climate {
    static func hints(_ all: [TempMark], species: Species, now: Date) -> [Hint] {
        guard let t = all.last, Day.count(t.at, now) <= 3 else { return [] }
        var out: [Hint] = []
        if let b = t.basking, !species.basking.contains(b) {
            let low = b < species.basking.lowerBound
            out.append(Hint(.watch, "ホットスポット \(Fmt.c(b))・\(low ? "低め" : "高め")",
                             "\(species.label)は \(Fmt.c(species.basking.lowerBound))〜\(Fmt.c(species.basking.upperBound)) が目安。\(low ? "消化が悪くなり、食べなくなります。" : "目や体を傷めることがあります。")"))
        }
        if let a = t.ambient, !species.ambient.contains(a) {
            out.append(Hint(.watch, "ケージの中 \(Fmt.c(a))", "目安は \(Fmt.c(species.ambient.lowerBound))〜\(Fmt.c(species.ambient.upperBound))。涼しい場所も残しましょう。"))
        }
        if let n = t.night, !species.night.contains(n) {
            out.append(Hint(.info, "夜 \(Fmt.c(n))", "夜は \(Fmt.c(species.night.lowerBound))〜\(Fmt.c(species.night.upperBound)) くらいに下がるのが自然です。"))
        }
        return out
    }
}

/// 体重。最新を4週ほど前とくらべる。
enum Weight {
    static func change(_ all: [WeightMark]) -> (ratio: Double, days: Int)? {
        guard let last = all.last else { return nil }
        guard let base = all.last(where: { Day.count($0.at, last.at) >= 21 }) else { return nil }
        return ((last.grams - base.grams) / base.grams, Day.count(base.at, last.at))
    }

    static func hints(_ all: [WeightMark], female: Bool, now: Date) -> [Hint] {
        guard let last = all.last, Day.count(last.at, now) <= 14, let c = change(all) else { return [] }
        let p = Fmt.pct(c.ratio)
        if c.ratio <= -0.10 {
            return [Hint(.urgent, "体重が\(c.days)日で\(p)", "1割以上減っています。食べているか・飲めているかを見て、早めに病院へ。")]
        }
        if c.ratio <= -0.05 {
            return [Hint(.watch, "体重が\(c.days)日で\(p)", "少し減っています。ごはんの量と温度を見直しましょう。")]
        }
        if female, c.ratio >= 0.15 {
            return [Hint(.info, "体重が\(c.days)日で\(p)", "メスはオスがいなくても卵を産むことがあります。深さのある産卵床を用意しておくと安心です。")]
        }
        return []
    }
}

enum Fmt {
    static func c(_ v: Double) -> String { "\(v.formatted(.number.precision(.fractionLength(0...1))))℃" }
    static func g(_ v: Double) -> String { "\(v.formatted(.number.precision(.fractionLength(0...1))))g" }

    static func pct(_ r: Double) -> String {
        let v = Int((r * 100).rounded())
        return v > 0 ? "+\(v)%" : "\(v)%"
    }

    static func num(_ s: String) -> Double? {
        let half = s.applyingTransform(.fullwidthToHalfwidth, reverse: false) ?? s
        return Double(half.trimmingCharacters(in: .whitespaces))
    }

    static func day(_ d: Date) -> String { d.formatted(.dateTime.month().day().weekday(.short)) }
    static func time(_ d: Date) -> String { d.formatted(.dateTime.hour(.twoDigits(amPM: .omitted)).minute(.twoDigits)) }

    static func ago(_ d: Date, now: Date = Date()) -> String {
        switch Day.count(d, now) {
        case 0: "きょう"
        case 1: "きのう"
        case let n: "\(n)日前"
        }
    }
}

/// 1匹ぶんの気づきをまとめる（強い順）。
enum Overview {
    static func hints(_ c: Chameleon, now: Date) -> [Hint] {
        let all = Hydration.hints(c.mistTimes, checks: c.checkMarks, target: c.species.mistsPerDay, now: now)
            + Weight.hints(c.weightMarks, female: c.sex == .female, now: now)
            + Climate.hints(c.tempMarks, species: c.species, now: now)
            + Dusting.hints(c.feedTimes, now: now)
            + Meals.hints(c.feedTimes, months: c.months, now: now)
        return all.enumerated().sorted { $0.element.level != $1.element.level ? $0.element.level > $1.element.level : $0.offset < $1.offset }.map(\.element)
    }
}
