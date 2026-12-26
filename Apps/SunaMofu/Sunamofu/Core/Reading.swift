import Foundation

/// 部屋の暑さ。気温（華氏）と湿度を足した数が150をこえると危険、という獣医学書の目安を使う。
enum Heat: Int, Comparable {
    case cool, comfy, warm, danger
    static func < (a: Heat, b: Heat) -> Bool { a.rawValue < b.rawValue }

    static func index(_ celsius: Double, _ humidity: Double) -> Double { celsius * 9 / 5 + 32 + humidity }

    /// メーターの針とグラフに使う数。かわいた暑い日も、判定とおなじ色の所まで上げる。
    static func meter(_ celsius: Double, _ humidity: Double) -> Double {
        let n = index(celsius, humidity)
        switch of(celsius, humidity) {
        case .danger: return max(n, 153)
        case .warm: return max(n, 142)
        default: return n
        }
    }

    /// 150は獣医学書の線。140・24℃・27℃・10℃は、早めに気づくためにアプリで決めた線。
    static func of(_ celsius: Double, _ humidity: Double) -> Heat {
        let n = index(celsius, humidity)
        if n > 150 || celsius >= 27 { return .danger }
        if n >= 140 || celsius >= 24 { return .warm }
        return celsius < 10 ? .cool : .comfy
    }

    var title: String { ["さむめ", "すずしい", "あつくなってきた", "あぶない暑さ"][rawValue] }
    var advice: String {
        switch self {
        case .cool: "すきま風が当たらないか見て、かくれ家をあたたかくしてあげましょう。"
        case .comfy: "もふもふにちょうどいい空気です。"
        case .warm: "エアコンをつけるか、設定を下げましょう。留守にする前なら早めに。"
        case .danger: "熱中症のおそれがあります。すぐに部屋を冷やしてください。ぐったり・よだれ・耳が赤いときは、すぐ動物病院へ。"
        }
    }
}

struct Alert: Identifiable, Equatable {
    var id: String
    var isUrgent: Bool
    var title: String
    var body: String
}

/// 1匹の記録から、気をつけたいことを拾う。
enum Reading {
    static func dayGap(_ a: Date, _ b: Date) -> Int {
        Calendar.current.dateComponents([.day], from: Calendar.current.startOfDay(for: a), to: Calendar.current.startOfDay(for: b)).day ?? 0
    }

    static func alerts(_ moments: [Moment], now: Date) -> [Alert] {
        var out: [Alert] = []
        let recent = moments.filter { $0.at <= now && dayGap($0.at, now) <= 2 }
        let signs = recent.reduce(into: Set<Sign>()) { $0.formUnion($1.signs) }
        if signs.contains(.limp) || signs.contains(.noPoop) {
            out.append(Alert(id: "gut", isUrgent: true, title: signs.contains(.limp) ? "ぐったりしていました" : "フンが出ていませんでした", body: "チンチラは食べない・出ない時間が長いと急に悪くなります。いまも続いていたら、すぐに動物病院に相談してください。"))
        }
        if signs.contains(.drool) || (signs.contains(.dropFood) && signs.contains(.noHay)) {
            out.append(Alert(id: "teeth", isUrgent: true, title: "歯がいたいのかもしれません", body: "よだれや、かたい牧草をいやがるのは、のびすぎた歯のサインのことがあります。奥歯は外から見えないので、病院でみてもらいましょう。"))
        } else if !signs.isDisjoint(with: [.dropFood, .noHay, .smallPoop]) {
            out.append(Alert(id: "eat", isUrgent: false, title: "食べ方・フンに気づきがあります", body: "体重もはかって、あすも同じか見てみましょう。続くときは病院へ。"))
        }
        if signs.contains(.furBite) {
            out.append(Alert(id: "fur", isUrgent: false, title: "毛をかじっていました", body: "かわいた空気やストレス、かゆみなどが理由のことがあります。部屋の物音や遊ぶ時間を見直してみましょう。"))
        }
        if let w = weight(moments, now: now) { out.append(w) }
        return out.sorted { $0.isUrgent && !$1.isUrgent }
    }

    /// 30日以内でいちばん重かったときとくらべる。5%で注意、10%で受診。
    static func weight(_ moments: [Moment], now: Date) -> Alert? {
        let list = moments.filter { $0.grams != nil && $0.at <= now }.sorted { $0.at < $1.at }
        guard let last = list.last, let g = last.grams, dayGap(last.at, now) <= 14,
              let top = list.dropLast().filter({ dayGap($0.at, last.at) <= 30 }).compactMap(\.grams).max(), top > 0 else { return nil }
        let loss = Double(top - g) / Double(top)
        guard loss >= 0.05 else { return nil }
        let text = "30日以内の\(top)gから\(g)gへ、\(Int(loss * 100 + 0.0001))%へっています。"
        return loss >= 0.10
            ? Alert(id: "weight", isUrgent: true, title: "体重が大きくへっています", body: text + "歯やおなかの不調が隠れていることがあります。早めに病院へ。")
            : Alert(id: "weight", isUrgent: false, title: "体重がへりぎみです", body: text + "牧草の減り方も見てあげましょう。")
    }

    /// きょうを入れて7日間の砂浴びの回数。
    static func recentBaths(_ baths: [Bath], now: Date) -> Int {
        baths.filter { $0.at <= now && dayGap($0.at, now) < 7 }.count
    }

    /// 砂浴びのひとこと。週2〜3回・1回15分までが目安。
    static func bathWord(count: Int, last: Date?, now: Date) -> String {
        if count > 7 { return "この7日は多めです。砂を入れすぎると目や皮ふがかわくことがあります。" }
        guard let last else { return "はじめての砂浴びをはかってみましょう。" }
        let gap = dayGap(last, now)
        if gap >= 4 { return "\(gap)日ぶりです。そろそろ砂浴びの時間です。" }
        return gap == 0 ? "きょうも、もふもふ。" : "前の砂浴びは\(gap)日前です。"
    }

    static func clock(_ seconds: Int) -> String { String(format: "%d:%02d", seconds / 60, seconds % 60) }
}
