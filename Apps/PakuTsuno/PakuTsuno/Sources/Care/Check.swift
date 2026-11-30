import Foundation

/// 気づき1件。
struct Note: Equatable, Identifiable {
    enum Rank: Int, Comparable {
        case hint, warn, stop
        static func < (a: Rank, b: Rank) -> Bool { a.rawValue < b.rawValue }
    }

    var rank: Rank
    var title: String
    var line: String
    var id: String { title }

    init(_ rank: Rank, _ title: String, _ line: String) {
        self.rank = rank
        self.title = title
        self.line = line
    }
}

/// ごはん。体重で間隔が変わる（ベビー2日・ヤング4日・アダルト7日）。
enum Feeding {
    /// 次のごはんの日。食べなかった・吐き戻したときは間隔の半分あけてから。
    static func next(_ all: [Bite], phase: Phase, now: Date) -> Date {
        guard let last = all.last else { return Cal.dawn(now) }
        let gap = last.end == .ate ? phase.every : max(1, phase.every / 2)
        return max(Cal.dawn(Cal.move(gap, last.at)), Cal.dawn(now))
    }

    static func notes(_ all: [Bite], phase: Phase, temp: Heat?, now: Date) -> [Note] {
        guard !all.isEmpty else { return [] }
        var out: [Note] = []
        if let v = all.last(where: { $0.end == .vomit }), Cal.diff(v.at, now) <= 3 {
            out.append(Note(.warn, "吐き戻した（\(Fmt.when(v.at, now: now))）", "大きすぎるエサや、温度が低いと消化できずに吐きます。次は小さめにして、間をあけましょう。"))
        }
        let last3 = all.suffix(3)
        if last3.count >= 2, last3.filter({ $0.end == .refused }).count >= 2 {
            let cold = temp.map { $0.c < 23 && Cal.diff($0.at, now) <= 2 } ?? false
            out.append(Note(.warn, "食べない日がつづく", cold ? "温度が \(Fmt.c(temp!.c)) と低めです。25℃前後まで上げると食欲が戻ることがあります。" : "脱皮の前や休眠に入る前は食べないことも。体重が落ちていないか見ましょう。"))
        }
        if phase == .adult {
            let ate = all.filter { $0.end == .ate && Cal.diff($0.at, now) < 7 }.count
            if ate >= 3 {
                out.append(Note(.hint, "1週間に\(ate)回食べた", "アダルトは週1回くらいで足ります。食べすぎは肥満や内臓の病気のもとです。"))
            }
        }
        return out
    }
}

/// 体重。30日でどれだけ増えた・減ったか。
enum Weight {
    /// 30日前に近い記録からの変化（%）。
    static func change(_ all: [Gram], now: Date) -> Double? {
        guard let last = all.last else { return nil }
        guard let base = all.last(where: { Cal.diff($0.at, last.at) >= 25 }), Cal.diff(base.at, last.at) <= 45, base.g > 0 else { return nil }
        return (last.g - base.g) / base.g * 100
    }

    static func notes(_ all: [Gram], phase: Phase, napping: Bool, now: Date) -> [Note] {
        var out: [Note] = []
        if let p = change(all, now: now) {
            if p <= -20 {
                out.append(Note(.stop, "体重が\(Fmt.pct(-p))減った", napping ? "休眠中でも2割減るのは危険です。起こして、両生類を診られる動物病院へ。" : "1か月で2割は危険です。両生類を診られる動物病院に相談しましょう。"))
            } else if p <= -10 {
                out.append(Note(.warn, "体重が\(Fmt.pct(-p))減った", napping ? "休眠中はすこしずつ減ります。1割をこえたら起こすことも考えて。" : "拒食がつづいていないか、温度は足りているか見ましょう。"))
            } else if phase == .adult, p >= 15 {
                out.append(Note(.hint, "体重が\(Fmt.pct(p))増えた", "アダルトでの急な増えは太りすぎかも。ごはんの間隔をあけてみて。"))
            }
        }
        if let last = all.last, Cal.diff(last.at, now) >= 30 {
            out.append(Note(.hint, "体重を測って\(Cal.diff(last.at, now))日", "月に1回は量ると、ごはんの間隔の目安と体調の変化がわかります。"))
        }
        return out
    }
}

/// 温度。ツノガエルは 25〜28℃。冷えると休眠に入る。
enum Warmth {
    static let comfy: ClosedRange<Double> = 25...28

    static func notes(_ all: [Heat], now: Date) -> [Note] {
        guard let t = all.last, Cal.diff(t.at, now) <= 2 else { return [] }
        if t.c < 20 { return [Note(.stop, "温度 \(Fmt.c(t.c))・寒すぎ", "このままだと休眠や消化不良になります。パネルヒーターを容器の下に。")] }
        if t.c < 23 { return [Note(.warn, "温度 \(Fmt.c(t.c))・低め", "目安は 25〜28℃。低いと食べたものを消化できず、吐き戻しの原因に。")] }
        if t.c > 31 { return [Note(.stop, "温度 \(Fmt.c(t.c))・暑すぎ", "ぐったりして命にかかわります。直射日光を避け、部屋を冷やしましょう。")] }
        if t.c > comfy.upperBound + 1 { return [Note(.warn, "温度 \(Fmt.c(t.c))・高め", "目安は 25〜28℃。床材の水も傷みやすくなります。")] }
        return []
    }
}

/// 床材。水だけ・キッチンペーパーは毎日、水苔は3日、ソイルは7日ごと。
enum Bed {
    static func due(_ days: [Date], bedding: Bedding, now: Date) -> Date {
        guard let last = days.last else { return Cal.dawn(now) }
        return Cal.dawn(Cal.move(bedding.every, last))
    }

    static func notes(_ days: [Date], bedding: Bedding, now: Date) -> [Note] {
        guard let last = days.last else { return [] }
        let late = Cal.diff(last, now) - bedding.every
        if late >= bedding.every + 1 {
            return [Note(.stop, "床材の水換えから\(Cal.diff(last, now))日", "フンのアンモニアは皮ふから吸いこまれて中毒のもとに。すぐ水をかえましょう。")]
        }
        if late >= 1 {
            return [Note(.warn, "床材の水換えが\(late)日おくれ", "\(bedding.label)は\(bedding.every == 1 ? "毎日" : "\(bedding.every)日ごと")が目安です。フンを見たらその日に。")]
        }
        return []
    }
}

/// 休眠（繭）。
enum Nap {
    static func days(_ spans: [Doze], now: Date) -> Int? {
        spans.last.flatMap { $0.to == nil ? Cal.diff($0.from, now) : nil }
    }

    static func notes(_ spans: [Doze], now: Date) -> [Note] {
        guard let d = days(spans, now: now) else { return [] }
        if d > 60 {
            return [Note(.warn, "休眠して\(d)日", "長い休眠は体力を使います。体重を量り、起こすときは温度を数日かけて上げましょう。")]
        }
        return [Note(.hint, "休眠中（\(d)日目）", "繭をむりにはがさないで。床材が乾ききらないよう、ときどき湿らせて。")]
    }
}

enum Fmt {
    static func c(_ v: Double) -> String { "\(v.formatted(.number.precision(.fractionLength(0...1))))℃" }
    static func g(_ v: Double) -> String { "\(v.formatted(.number.precision(.fractionLength(0...1))))g" }
    static func pct(_ v: Double) -> String { "\(Int(v.rounded()))%" }

    static func read(_ s: String) -> Double? {
        let half = s.applyingTransform(.fullwidthToHalfwidth, reverse: false) ?? s
        return Double(half.trimmingCharacters(in: .whitespaces))
    }

    static func date(_ d: Date) -> String { d.formatted(.dateTime.month().day().weekday(.short)) }
    static func time(_ d: Date) -> String { d.formatted(.dateTime.hour(.twoDigits(amPM: .omitted)).minute(.twoDigits)) }

    static func when(_ d: Date, now: Date = Date()) -> String {
        switch Cal.diff(d, now) {
        case 0: "きょう"
        case 1: "きのう"
        case let n: "\(n)日前"
        }
    }

    static func until(_ d: Date, now: Date = Date()) -> String {
        switch Cal.diff(now, d) {
        case ..<0: "\(-Cal.diff(now, d))日おくれ"
        case 0: "きょう"
        case 1: "あした"
        case let n: "\(n)日後"
        }
    }
}

/// 1匹ぶんの気づき（強い順・同じ強さは書いた順）。
enum Overview {
    static func notes(_ f: Frog, now: Date) -> [Note] {
        let temps = f.temps
        let napping = Nap.days(f.napSpans, now: now) != nil
        var all = Warmth.notes(temps, now: now)
            + Weight.notes(f.grams, phase: f.phase, napping: napping, now: now)
            + Bed.notes(f.wetDays, bedding: f.bedding, now: now)
            + Nap.notes(f.napSpans, now: now)
        if !napping { all += Feeding.notes(f.bites, phase: f.phase, temp: temps.last, now: now) }
        return all.enumerated().sorted {
            $0.element.rank != $1.element.rank ? $0.element.rank > $1.element.rank : $0.offset < $1.offset
        }.map(\.element)
    }
}
