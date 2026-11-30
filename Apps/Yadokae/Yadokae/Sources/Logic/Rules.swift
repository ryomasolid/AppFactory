import Foundation

/// 気づき1件。
struct Sign: Equatable, Identifiable {
    enum Tone: Int, Comparable {
        case info, care, danger
        static func < (a: Tone, b: Tone) -> Bool { a.rawValue < b.rawValue }
    }

    var tone: Tone
    var head: String
    var text: String
    var id: String { head }

    init(_ tone: Tone, _ head: String, _ text: String) {
        self.tone = tone
        self.head = head
        self.text = text
    }
}

/// 温度と湿度。オカヤドカリはエラを湿らせて息をするので、乾燥がいちばん危ない。
enum Air {
    static let temps: ClosedRange<Double> = 24...28
    static let humids: ClosedRange<Double> = 70...80

    static func signs(_ all: [AirMark], now: Date) -> [Sign] {
        guard let a = all.last, Days.count(a.at, now) <= 2 else { return [] }
        var out: [Sign] = []
        if a.humid < 60 {
            out.append(Sign(.danger, "湿度 \(Fmt.pct(a.humid))・乾きすぎ", "エラが乾くと息ができません。霧吹きをして、ふたのすき間を減らしましょう。"))
        } else if a.humid < humids.lowerBound {
            out.append(Sign(.care, "湿度 \(Fmt.pct(a.humid))・低め", "目安は 70〜80%。砂を湿らせ、水皿を広くすると上がります。"))
        } else if a.humid > 90 {
            out.append(Sign(.info, "湿度 \(Fmt.pct(a.humid))・蒸れぎみ", "カビやダニが出やすくなります。ふたを少しあけて風を通して。"))
        }
        if a.temp < 20 {
            out.append(Sign(.danger, "温度 \(Fmt.deg(a.temp))・寒すぎ", "動けなくなり、命にかかわります。パネルヒーターをケースの横か下に。"))
        } else if a.temp < 22 {
            out.append(Sign(.care, "温度 \(Fmt.deg(a.temp))・低め", "目安は 24〜28℃。冬はヒーターと保温を。"))
        } else if a.temp > 30 {
            out.append(Sign(.danger, "温度 \(Fmt.deg(a.temp))・暑すぎ", "ぐったりして弱ります。直射日光を避け、部屋を冷やしましょう。"))
        } else if a.temp > temps.upperBound {
            out.append(Sign(.care, "温度 \(Fmt.deg(a.temp))・高め", "目安は 24〜28℃。ヒーターの当たる面を減らして。"))
        }
        return out
    }
}

/// 水皿。真水と海水、両方を毎日かえるのが目安。
enum Water {
    static func since(_ all: [DishMark], salt: Bool, now: Date) -> Int? {
        all.last { salt ? $0.which.salt : $0.which.fresh }.map { Days.count($0.at, now) }
    }

    static func signs(_ all: [DishMark], now: Date) -> [Sign] {
        guard !all.isEmpty else { return [] }
        var out: [Sign] = []
        for salt in [false, true] {
            let name = salt ? "海水" : "真水"
            guard let d = since(all, salt: salt, now: now) else {
                out.append(Sign(.care, "\(name)の記録がありません", salt ? "海水も飲みます。人工海水を規定の濃さで溶かして、皿に入れましょう。" : "真水はカルキを抜いてから入れましょう。"))
                continue
            }
            if d >= 4 {
                out.append(Sign(.danger, "\(name)を\(d)日かえていません", "水皿はフンや砂ですぐ汚れます。毎日かえるのが目安です。"))
            } else if d >= 2 {
                out.append(Sign(.care, "\(name)は\(d)日前にかえたまま", "毎日かえるのが目安です。"))
            }
        }
        return out
    }
}

/// ごはん。少しずつ毎日、いろいろなものを。
enum Feed {
    static func signs(_ all: [SnackMark], now: Date) -> [Sign] {
        guard let last = all.last else { return [] }
        var out: [Sign] = []
        let d = Days.count(last.at, now)
        if d >= 3 {
            out.append(Sign(.care, "ごはんから\(d)日", "夜に食べるので、夕方に少し入れて、翌朝に残りを片づけましょう。"))
        }
        let week = all.filter { Days.count($0.at, now) < 7 }
        if week.count >= 5, Set(week.map(\.menu)).count == 1 {
            out.append(Sign(.info, "1週間おなじごはん", "くだもの・野菜・にぼしなど、いろいろ混ぜると色つやがよくなります。"))
        }
        let two = all.filter { Days.count($0.at, now) < 14 }
        if two.count >= 7, !two.contains(where: { $0.menu == .fish }) {
            out.append(Sign(.info, "2週間たんぱく質なし", "にぼしや乾燥えびを、ときどき入れてあげましょう。殻づくりに役立ちます。"))
        }
        return out
    }
}

/// ケースのつくり：砂の深さと空き貝殻。
enum Setup {
    static func signs(depth: Double, spare: Int, sizes: [Size]) -> [Sign] {
        var out: [Sign] = []
        if let need = sizes.map(\.needDepth).max(), depth < need {
            out.append(Sign(.care, "砂が浅め（\(Fmt.cm(depth))）", "脱皮で潜るには \(Fmt.cm(need)) ほど要ります。いちばん大きい子の3倍が目安です。"))
        }
        if !sizes.isEmpty, spare < sizes.count * 2 {
            out.append(Sign(.info, "空き貝殻が\(spare)個", "1匹に2〜3個、少し大きめの貝殻を入れておくと、引っ越しで取り合いになりません。"))
        }
        return out
    }
}

/// 1匹ごと：脱皮・引っ越し・ようす。
enum Crab {
    /// 潜っている日数（潜っていなければ nil）。
    static func buried(_ digs: [DigMark], now: Date) -> Int? {
        digs.last.flatMap { $0.up == nil ? Days.count($0.down, now) : nil }
    }

    /// これまでの脱皮の日数（出てきた回だけ）。
    static func spans(_ digs: [DigMark]) -> [Int] {
        digs.compactMap { d in d.up.map { Days.count(d.down, $0) } }
    }

    static func signs(name: String, digs: [DigMark], shells: [Date], peeks: [PeekMark], now: Date) -> [Sign] {
        var out: [Sign] = []
        if let d = buried(digs, now: now) {
            if d > 60 {
                out.append(Sign(.care, "\(name)が潜って\(d)日", "大きい子は2か月以上かかることも。掘り起こさず、湿度を保って待ちましょう。"))
            } else {
                out.append(Sign(.info, "\(name)は脱皮中（\(d)日目）", "掘り起こさないで。上の砂を乾かさないよう、霧吹きは表面だけに。"))
            }
        } else if let up = digs.last?.up, Days.count(up, now) <= 3 {
            out.append(Sign(.info, "\(name)が脱皮から出てきた", "脱いだ殻は食べてカルシウムにするので、しばらくそのままに。"))
        }
        if shells.filter({ Days.count($0, now) < 14 }).count >= 3 {
            out.append(Sign(.info, "\(name)がよく引っ越す", "合う貝殻が少ないのかも。少し大きめで口の形の違う貝殻を足してみて。"))
        }
        let recent = peeks.filter { Days.count($0.day, now) <= 2 }
        if let p = recent.last {
            if p.leg == .naked {
                out.append(Sign(.danger, "\(name)が貝から出ている", "からだが乾くと危険です。合いそうな空き貝殻をそばに置き、湿度を上げて。"))
            } else if p.leg == .lost {
                out.append(Sign(.info, "\(name)の脚が欠けた", "脚は脱皮で生えかわります。ほかの子にいじめられていないかも見てあげて。"))
            }
            if p.mood == .limp {
                out.append(Sign(.danger, "\(name)が貝からだらり", "弱っているサインです。温度・湿度・水皿をすぐ確かめて。"))
            }
            if p.feeler == .slow, recent.filter({ $0.feeler == .slow }).count >= 2 {
                out.append(Sign(.care, "\(name)の触角が鈍い", "2日つづいています。脱皮が近いか、寒さ・乾燥のことがあります。"))
            }
        }
        return out
    }
}

enum Fmt {
    static func deg(_ v: Double) -> String { "\(v.formatted(.number.precision(.fractionLength(0...1))))℃" }
    static func pct(_ v: Double) -> String { "\(Int(v.rounded()))%" }
    static func cm(_ v: Double) -> String { "\(v.formatted(.number.precision(.fractionLength(0...1))))cm" }

    static func number(_ s: String) -> Double? {
        let half = s.applyingTransform(.fullwidthToHalfwidth, reverse: false) ?? s
        return Double(half.trimmingCharacters(in: .whitespaces))
    }

    static func day(_ d: Date) -> String { d.formatted(.dateTime.month().day().weekday(.short)) }
    static func hm(_ d: Date) -> String { d.formatted(.dateTime.hour(.twoDigits(amPM: .omitted)).minute(.twoDigits)) }

    static func ago(_ d: Date, now: Date = Date()) -> String {
        switch Days.count(d, now) {
        case 0: "きょう"
        case 1: "きのう"
        case let n: "\(n)日前"
        }
    }
}

/// ケース1つぶんの気づき（強い順・同じ強さは書いた順）。
enum Digest {
    static func signs(_ h: Habitat, now: Date) -> [Sign] {
        var all = Air.signs(h.airMarks, now: now) + Water.signs(h.dishMarks, now: now) + Feed.signs(h.snackMarks, now: now)
        for y in h.members {
            all += Crab.signs(name: y.name, digs: y.digMarks, shells: y.shellDays, peeks: y.peekMarks, now: now)
        }
        all += Setup.signs(depth: h.sandDepth, spare: h.spareShells, sizes: h.members.map(\.size))
        return all.enumerated().sorted {
            $0.element.tone != $1.element.tone ? $0.element.tone > $1.element.tone : $0.offset < $1.offset
        }.map(\.element)
    }
}
