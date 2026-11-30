import Foundation

/// 気づき1件。
struct Flag: Equatable, Identifiable {
    enum Level: Int, Comparable {
        case tip, mind, act
        static func < (a: Level, b: Level) -> Bool { a.rawValue < b.rawValue }
    }

    var level: Level
    var title: String
    var detail: String
    var id: String { title }

    init(_ level: Level, _ title: String, _ detail: String) {
        self.level = level
        self.title = title
        self.detail = detail
    }
}

/// 体重。小さなからだなので、2週間で5%の減りでも気にかける。
enum Scale {
    /// 14日前に近い記録からの変化（%）。
    static func drift(_ all: [Mass]) -> Double? {
        guard let last = all.last,
              let base = all.last(where: { When.gap($0.at, last.at) >= 10 }),
              When.gap(base.at, last.at) <= 21, base.g > 0 else { return nil }
        return (last.g - base.g) / base.g * 100
    }

    static func alerts(_ all: [Mass], now: Date) -> [Flag] {
        var out: [Flag] = []
        if let d = drift(all) {
            if d <= -10 {
                out.append(Flag(.act, "2週間で\(Say.pct(-d))減った", "1割の減りは小さなからだには大きな変化です。エキゾチックアニマルを診られる動物病院に相談を。"))
            } else if d <= -5 {
                out.append(Flag(.mind, "2週間で\(Say.pct(-d))減った", "食べ残しや寒さ、ストレスがないか見てあげましょう。"))
            } else if d >= 10 {
                out.append(Flag(.tip, "2週間で\(Say.pct(d))増えた", "果物やおやつが多いと太りやすくなります。ごはんの割合を見直してみて。"))
            }
        }
        if let last = all.last, When.gap(last.at, now) >= 14 {
            out.append(Flag(.tip, "体重を量って\(When.gap(last.at, now))日", "週に1回、キッチンスケールで量ると変化に気づきやすくなります。"))
        }
        return out
    }
}

/// ごはん。果物にかたよらず、たんぱく質を3割ほど。カルシウムは毎日。
enum Diet {
    struct Mix: Equatable {
        var fruit: Double
        var veggie: Double
        var protein: Double
        var nectar: Double
    }

    /// 7日分の割合（0〜1）。
    static func mix(_ all: [Dish], now: Date) -> Mix? {
        let week = all.filter { When.gap($0.at, now) < 7 }
        let total = Double(week.map(\.total).reduce(0, +))
        guard week.count >= 3, total > 0 else { return nil }
        func s(_ k: (Dish) -> Int) -> Double { Double(week.map(k).reduce(0, +)) / total }
        return Mix(fruit: s { $0.fruit }, veggie: s { $0.veggie }, protein: s { $0.protein }, nectar: s { $0.nectar })
    }

    static func alerts(_ all: [Dish], now: Date) -> [Flag] {
        guard let last = all.last else { return [] }
        var out: [Flag] = []
        if let m = mix(all, now: now) {
            if m.fruit + m.nectar > 0.5 {
                out.append(Flag(.mind, "甘いものが\(Say.pct((m.fruit + m.nectar) * 100))", "果物とネクターが半分をこえると、カルシウムが足りなくなりがち。野菜と虫・ペレットを増やして。"))
            }
            if m.protein < 0.2 {
                out.append(Flag(.mind, "たんぱく質が\(Say.pct(m.protein * 100))", "虫やペレットなどのたんぱく質は、皿の3割くらいが目安です。"))
            }
        }
        let recent = all.filter { When.gap($0.at, now) < 7 }
        if recent.count >= 3, !recent.contains(where: \.calcium) {
            out.append(Flag(.act, "1週間カルシウムなし", "カルシウム不足は後ろ脚がまひする病気（低カルシウム症）の原因に。ごはんにふりかけましょう。"))
        }
        let last3 = all.suffix(3)
        if last3.count == 3, last3.filter({ $0.left == .most }).count >= 2 {
            out.append(Flag(.mind, "ほとんど残す日がつづく", "体重と部屋の温度を確かめて。好きなものだけ食べていないかも見てあげて。"))
        }
        if When.gap(last.at, now) >= 2 {
            out.append(Flag(.mind, "ごはんの記録が\(When.gap(last.at, now))日ない", "フクロモモンガは毎晩ごはんを食べます。"))
        }
        return out
    }
}

/// 部屋の温度。寒さに弱く、20℃を下まわると動けなくなることも。
enum Room {
    static let comfy: ClosedRange<Double> = 24...28

    static func alerts(_ all: [Temp], now: Date) -> [Flag] {
        guard let t = all.last, When.gap(t.at, now) <= 2 else { return [] }
        if t.c < 20 { return [Flag(.act, "室温 \(Say.c(t.c))・寒すぎ", "体温が下がって動けなくなる（低体温）ことがあります。ケージをヒーターで温めて。")] }
        if t.c < 22 { return [Flag(.mind, "室温 \(Say.c(t.c))・低め", "目安は 24〜28℃。寝袋の近くにパネルヒーターを。")] }
        if t.c > 31 { return [Flag(.act, "室温 \(Say.c(t.c))・暑すぎ", "熱中症の心配があります。エアコンで部屋を冷やしましょう。")] }
        if t.c > 29 { return [Flag(.mind, "室温 \(Say.c(t.c))・高め", "目安は 24〜28℃。直射日光の当たらない場所に。")] }
        return []
    }
}

/// 夜のようす。直近2日を見る。
enum Night {
    static func alerts(_ all: [Evening], now: Date) -> [Flag] {
        let recent = all.filter { When.gap($0.day, now) <= 2 }
        guard let e = recent.last else { return [] }
        var out: [Flag] = []
        if e.fur == .bitten {
            out.append(Flag(.act, "毛やからだにかじった跡", "自咬（じこう）のサインかも。ストレスや痛みで自分をかじります。早めに動物病院へ。"))
        } else if e.fur == .thin {
            out.append(Flag(.mind, "毛が薄いところがある", "なめすぎ・かじりすぎのはじまりのことも。さみしさや退屈がないか見てあげて。"))
        }
        if e.pace == .slow, recent.filter({ $0.pace == .slow }).count >= 2 {
            out.append(Flag(.mind, "夜にあまり動かない日がつづく", "夜行性なのに動かないのは、寒さや体調不良のサインのことがあります。"))
        }
        if recent.filter({ $0.voice == .crab }).count >= 2 {
            out.append(Flag(.tip, "ジコジコ（威嚇）がつづく", "こわい・いやだの声です。急にさわらず、においのついた布で少しずつ慣らして。"))
        }
        return out
    }
}

/// ふれあい。毎日の時間で人に慣れる。
enum Bond {
    static func week(_ all: [Hug], now: Date) -> Int {
        all.filter { When.gap($0.at, now) < 7 }.map(\.minutes).reduce(0, +)
    }

    static func alerts(_ all: [Hug], now: Date) -> [Flag] {
        guard let last = all.last else { return [] }
        let d = When.gap(last.at, now)
        if d >= 3 {
            return [Flag(.tip, "ふれあいから\(d)日", "群れでくらす動物なので、毎日少しでもポーチに入れて持ち歩くと安心します。")]
        }
        return []
    }
}

enum Say {
    static func c(_ v: Double) -> String { "\(v.formatted(.number.precision(.fractionLength(0...1))))℃" }
    static func g(_ v: Double) -> String { "\(v.formatted(.number.precision(.fractionLength(0...1))))g" }
    static func pct(_ v: Double) -> String { "\(Int(v.rounded()))%" }

    static func parse(_ s: String) -> Double? {
        let half = s.applyingTransform(.fullwidthToHalfwidth, reverse: false) ?? s
        return Double(half.trimmingCharacters(in: .whitespaces))
    }

    static func day(_ d: Date) -> String { d.formatted(.dateTime.month().day().weekday(.short)) }
    static func clock(_ d: Date) -> String { d.formatted(.dateTime.hour(.twoDigits(amPM: .omitted)).minute(.twoDigits)) }

    static func ago(_ d: Date, now: Date = Date()) -> String {
        switch When.gap(d, now) {
        case 0: "きょう"
        case 1: "きのう"
        case let n: "\(n)日前"
        }
    }
}

/// 1匹ぶんの気づき（強い順・同じ強さは書いた順）。
enum Board {
    static func alerts(_ g: Glider, now: Date) -> [Flag] {
        let all = Night.alerts(g.evenings, now: now)
            + Scale.alerts(g.weights, now: now)
            + Diet.alerts(g.dishes, now: now)
            + Room.alerts(g.temps, now: now)
            + Bond.alerts(g.hugs, now: now)
        return all.enumerated().sorted {
            $0.element.level != $1.element.level ? $0.element.level > $1.element.level : $0.offset < $1.offset
        }.map(\.element)
    }
}
