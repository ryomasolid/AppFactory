import Foundation

/// 飼われることの多い種。卵から成虫までの日数は、25℃前後での目安の幅。
enum Species: String, Codable, CaseIterable, Identifiable {
    case kuro, muneaka, tobiiro, kuroyama, other
    var id: String { rawValue }
    var name: String {
        switch self {
        case .kuro: "クロオオアリ"
        case .muneaka: "ムネアカオオアリ"
        case .tobiiro: "トビイロケアリ"
        case .kuroyama: "クロヤマアリ"
        case .other: "そのほか"
        }
    }
    /// 卵を見つけてから、はじめの働きアリが出るまで
    var firstWorker: ClosedRange<Int> {
        switch self {
        case .kuro, .muneaka: 40...70
        case .tobiiro, .kuroyama: 35...60
        case .other: 35...75
        }
    }
    var note: String {
        switch self {
        case .kuro: "日本最大級。5〜6月の むし暑い夕方に 結婚飛行。ゆっくり ふえます。"
        case .muneaka: "胸が赤い 森のアリ。暑さが にがて。春に 結婚飛行。"
        case .tobiiro: "小さくて ふえるのが 早い。7〜8月に 結婚飛行。すき間から 逃げやすい。"
        case .kuroyama: "足が速く、光と しんどうに びんかん。6〜7月に 結婚飛行。"
        case .other: "外国産のアリは、飼う前に 法律（植物防疫法・外来生物法）を 確かめてください。"
        }
    }
}

struct Colony: Codable, Identifiable, Equatable {
    var id = UUID()
    var name: String
    var species: Species = .kuro
    /// 女王をむかえた日
    var since: Date = .now
    var logs: [Log] = []
    var sleeps: [Winter] = []

    var last: Log? { logs.last }
    var asleep: Winter? { sleeps.last.flatMap { $0.end == nil ? $0 : nil } }

    mutating func write(_ l: Log) { logs.removeAll { $0.id == l.id }; logs.append(l); logs.sort { $0.at < $1.at } }
    /// いちばん新しい「数えた」記録
    var count: Count? { logs.last { $0.count != nil }?.count }
    func latest(_ k: Care) -> Date? { logs.last { $0.cares.contains(k) }?.at }
}

/// 巣の中の数。数えきれないときは、だいたいでよい。
struct Count: Codable, Equatable {
    var eggs = 0, larvae = 0, pupae = 0, workers = 0, queens = 1
    var total: Int { eggs + larvae + pupae + workers }
}

enum Care: String, Codable, CaseIterable, Identifiable {
    case water, honey, protein, trash
    var id: String { rawValue }
    var name: String {
        switch self {
        case .water: "給水"
        case .honey: "みつ"
        case .protein: "虫"
        case .trash: "ゴミ・カビ取り"
        }
    }
    var icon: String {
        switch self {
        case .water: "drop.fill"
        case .honey: "hexagon.fill"
        case .protein: "ladybug.fill"
        case .trash: "trash.fill"
        }
    }
}

/// 観察1回分。1日に何回あってもよい。
struct Log: Codable, Identifiable, Equatable {
    var id = UUID()
    var at: Date = .now
    var count: Count?
    var cares: Set<Care> = []
    var temp: Double?
    var text = ""
    var photo: String?
    var hollow: Bool { count == nil && cares.isEmpty && temp == nil && text.isEmpty && photo == nil }
}

struct Winter: Codable, Equatable {
    var start: Date
    var end: Date?
}

/// 種と巣の大きさから、つぎの世話の日と 見こみを出す。
enum Foreman {
    static let cal = Calendar(identifier: .gregorian)
    static func days(_ a: Date, _ b: Date) -> Int { cal.dateComponents([.day], from: cal.startOfDay(for: a), to: cal.startOfDay(for: b)).day ?? 0 }
    static func plus(_ n: Int, _ d: Date) -> Date { cal.date(byAdding: .day, value: n, to: cal.startOfDay(for: d))! }

    enum Stage: Int, CaseIterable {
        case founding, first, growing, city
        var title: String { ["女王だけの時期", "はじめの家族", "育つ巣", "大きな町"][rawValue] }
        var range: String { ["働きアリ 0", "1〜20", "21〜100", "101〜"][rawValue] }
        init(workers: Int) { self = workers == 0 ? .founding : workers <= 20 ? .first : workers <= 100 ? .growing : .city }
    }

    /// 世話の間隔（日）。nil は、いまは いらない。冬眠中は水だけ、2週間ごと。
    static func interval(_ k: Care, workers: Int, asleep: Bool) -> Int? {
        if asleep { return k == .water ? 14 : nil }
        switch (k, Stage(workers: workers)) {
        case (.water, _): return 7
        case (.honey, .founding), (.protein, .founding), (.trash, .founding): return nil
        case (.honey, .first): return 5
        case (.honey, _): return 3
        case (.protein, .first): return 7
        case (.protein, .growing): return 4
        case (.protein, .city): return 2
        case (.trash, .first): return 14
        case (.trash, _): return 7
        }
    }

    struct Due: Identifiable, Equatable {
        var care: Care
        var day: Date
        /// 0 はきょう、マイナスは すぎた日数
        var left: Int
        var id: Care { care }
    }

    static func dues(_ c: Colony, now: Date) -> [Due] {
        Care.allCases.compactMap { k in
            guard let every = interval(k, workers: c.count?.workers ?? 0, asleep: c.asleep != nil) else { return nil }
            // 冬眠の始まりは、水を確かめた日として数える
            let from = [c.latest(k), k == .water ? c.asleep?.start : nil].compactMap { $0 }.max() ?? c.since
            let d = plus(every, from)
            return Due(care: k, day: d, left: days(now, d))
        }.sorted { $0.left < $1.left }
    }

    /// はじめの働きアリの見こみ。卵を はじめて記録した日から数える。
    static func firstWorker(_ c: Colony) -> ClosedRange<Date>? {
        guard !c.logs.contains(where: { ($0.count?.workers ?? 0) > 0 }), let egg = c.logs.first(where: { ($0.count?.eggs ?? 0) > 0 })?.at else { return nil }
        let r = c.species.firstWorker
        return plus(r.lowerBound, egg)...plus(r.upperBound, egg)
    }

    struct Notice: Identifiable, Equatable { var id: String; var hot: Bool; var title: String; var body: String }

    static func notices(_ c: Colony, now: Date) -> [Notice] {
        var n: [Notice] = []
        let counts = c.logs.filter { $0.count != nil }
        if let q = c.count?.queens, q == 0 { n.append(.init(id: "queen", hot: true, title: "女王が いません", body: "女王がいないと、働きアリは もう ふえません。見まちがいでないか、暗い場所も 確かめて。")) }
        if counts.count >= 2, let a = counts[counts.count - 2].count?.workers, let b = counts.last?.count?.workers, a >= 5, Double(b) <= Double(a) * 0.7 {
            n.append(.init(id: "loss", hot: true, title: "働きアリが \(a - b)匹 へりました", body: "かわき・暑さ・カビ・すき間からの脱走を 確かめましょう。"))
        }
        if let l = c.logs.last(where: { $0.temp != nil }), let t = l.temp, days(l.at, now) <= 1 {
            if c.asleep != nil {
                if t > 15 { n.append(.init(id: "warm", hot: true, title: "冬眠には あたたかすぎます（\(Words.num(t))℃）", body: "目がさめて 力を使ってしまいます。5〜10℃くらいの 暗い所へ。")) }
                if t < 2 { n.append(.init(id: "ice", hot: true, title: "こおりそうです（\(Words.num(t))℃）", body: "0℃を下回ると 命にかかわります。すぐ 5℃くらいの所へ。")) }
            } else if t >= 32 { n.append(.init(id: "hot", hot: true, title: "巣が 暑すぎます（\(Words.num(t))℃）", body: "日の当たらない、すずしい所へ。水も 確かめて。")) }
        }
        if let w = c.asleep {
            let d = days(w.start, now)
            if d >= 150 { n.append(.init(id: "wake", hot: false, title: "冬眠 \(d)日目。そろそろ 春です", body: "1〜2週間かけて 少しずつ 室温へ。目がさめたら、まず水と みつを。")) }
        } else {
            let m = cal.component(.month, from: now)
            if (m >= 11 || m <= 1), !c.sleeps.contains(where: { $0.end.map { days($0, now) < 120 } ?? true }) {
                n.append(.init(id: "winter", hot: false, title: "冬ごしの じゅんびを", body: "日本のアリは 冬に 3〜5か月 休みます。エサを へらし、2週間ほどかけて 5〜10℃へ。"))
            }
        }
        return n
    }

    /// 広さのめやす：いまの巣の 部屋の数（絵で使う）
    static func rooms(workers: Int) -> Int { workers == 0 ? 2 : min(7, 3 + Int(log10(Double(workers) + 1) * 1.7)) }
}

enum Words {
    static let ja = Locale(identifier: "ja_JP")
    static func num(_ v: Double) -> String { v.truncatingRemainder(dividingBy: 1) == 0 ? "\(Int(v))" : String(format: "%.1f", v) }
    static func day(_ d: Date) -> String { d.formatted(.dateTime.month().day().locale(ja)) }
    static func full(_ d: Date) -> String { d.formatted(.dateTime.month().day().weekday().hour().minute().locale(ja)) }
    static func left(_ n: Int) -> String { n == 0 ? "きょう" : n > 0 ? "あと\(n)日" : "\(-n)日すぎ" }
    static func parse(_ s: String) -> Double? { Double((s.applyingTransform(.fullwidthToHalfwidth, reverse: false) ?? s).trimmingCharacters(in: .whitespaces)).flatMap { (-20...60).contains($0) ? $0 : nil } }
}
