import Foundation

/// 画面に出す気づき1件。
struct Notice: Equatable, Identifiable {
    enum Weight: Int, Comparable {
        case hint, watch, urgent
        static func < (a: Weight, b: Weight) -> Bool { a.rawValue < b.rawValue }
    }

    var weight: Weight
    var title: String
    var body: String
    var id: String { title }

    init(_ weight: Weight, _ title: String, _ body: String) {
        self.weight = weight
        self.title = title
        self.body = body
    }
}

/// ビタミンC。モルモットは体の中で作れないので、毎日ごはんからとる。
enum Vita {
    /// 体重 1kg あたりの1日の目安（mg）。ふだん 10、多めにしたいとき 30。
    static let perKg = 10.0
    static let boostPerKg = 30.0
    /// 体重の記録がないときの仮の体重。
    static let fallbackGrams = 900.0
    /// ペレットはふつう開封から90日ほどでビタミンCが減っていく。
    static let pelletDays = 90

    static func need(grams: Double?, boost: Bool) -> Double {
        let kg = (grams ?? fallbackGrams) / 1000
        return (kg * (boost ? boostPerKg : perKg)).rounded()
    }

    /// その日の合計（mg）。
    static func total(_ all: [Dose], on day: Date) -> Double {
        all.filter { Day.same($0.at, day) }.map(\.mg).reduce(0, +)
    }

    /// 直近7日（記録をはじめてから7日未満ならその日数）の1日平均。3日分そろうまでは nil。
    static func average(_ all: [Dose], now: Date) -> Double? {
        guard let first = all.first else { return nil }
        let span = min(7, Day.between(first.at, now) + 1)
        guard span >= 3 else { return nil }
        let sum = all.filter { Day.between($0.at, now) < span }.map(\.mg).reduce(0, +)
        return sum / Double(span)
    }

    /// 直近7日で目安に届いた日数。
    static func metDays(_ all: [Dose], need: Double, now: Date) -> Int {
        Day.last(7, now).filter { total(all, on: $0) >= need }.count
    }

    static func notices(_ all: [Dose], need: Double, pelletOpened: Date?, now: Date) -> [Notice] {
        var out: [Notice] = []
        if let last = all.last {
            let gap = Day.between(last.at, now)
            if gap >= 2 {
                out.append(Notice(.watch, "ビタミンCの記録が\(gap)日ない", "モルモットはビタミンCを体の中で作れず、ためておくこともできません。毎日あげましょう。"))
            }
            if let avg = average(all, now: now), need > 0 {
                if avg < need * 0.5 {
                    out.append(Notice(.urgent, "ビタミンCが目安の半分以下", "1週間の平均が1日\(Fmt.mg(avg))（目安\(Fmt.mg(need))）。不足がつづくと壊血病になり、関節の痛みや歯ぐきの出血が出ます。"))
                } else if avg < need {
                    out.append(Notice(.watch, "ビタミンCが少し足りない", "1週間の平均が1日\(Fmt.mg(avg))（目安\(Fmt.mg(need))）。赤ピーマンやパセリを少し足してみて。"))
                }
            }
            let week = all.filter { Day.between($0.at, now) < 7 }
            let sweet = week.filter { $0.food?.sweet == true }.map(\.mg).reduce(0, +)
            let sum = week.map(\.mg).reduce(0, +)
            if sum > 0, sweet / sum > 0.4 {
                out.append(Notice(.hint, "ビタミンCの多くが果物から", "キウイやいちごは糖分が多いので、ときどきのおやつに。ピーマンや葉物を中心にしましょう。"))
            }
        }
        if let opened = pelletOpened {
            let d = Day.between(opened, now)
            if d >= pelletDays {
                out.append(Notice(.hint, "ペレットを開けて\(d)日", "ビタミンCは空気や光で少しずつ減ります。小分けにするか、新しい袋に替えましょう。"))
            }
        }
        return out
    }
}

/// 体重。モルモットは具合が悪くても隠すので、体重の減りがいちばん早いサイン。
enum Heft {
    /// 7〜21日前の記録のうち14日前に近いものからの変化（%）。
    static func change(_ all: [Gram]) -> Double? {
        guard let last = all.last else { return nil }
        let base = all.dropLast()
            .filter { (7...21).contains(Day.between($0.at, last.at)) }
            .min { abs(Day.between($0.at, last.at) - 14) < abs(Day.between($1.at, last.at) - 14) }
        guard let base, base.value > 0 else { return nil }
        return (last.value - base.value) / base.value * 100
    }

    static func notices(_ all: [Gram], now: Date) -> [Notice] {
        var out: [Notice] = []
        if let c = change(all) {
            if c <= -10 {
                out.append(Notice(.urgent, "2週間で\(Fmt.pct(-c))減った", "体重の1割は大きな変化です。歯や胃腸の病気のことがあるので、小動物を診られる動物病院に相談を。"))
            } else if c <= -5 {
                out.append(Notice(.watch, "2週間で\(Fmt.pct(-c))減った", "牧草の減りと食べ方を見てあげましょう。前歯がのびて食べにくくなっていることもあります。"))
            }
        }
        if let last = all.last, Day.between(last.at, now) >= 10 {
            out.append(Notice(.hint, "体重を量って\(Day.between(last.at, now))日", "週に1回、同じ時間にキッチンスケールで量ると変化に気づけます。"))
        }
        return out
    }
}

/// 部屋。暑さと湿気に弱い。
enum Room {
    static let comfy: ClosedRange<Double> = 18...26

    static func notices(_ all: [Air], now: Date) -> [Notice] {
        guard let a = all.last, Day.between(a.at, now) <= 2 else { return [] }
        var out: [Notice] = []
        if a.temp > 28 {
            out.append(Notice(.urgent, "室温 \(Fmt.c(a.temp))・暑すぎ", "モルモットは汗をかけず、熱中症になりやすい動物です。すぐにエアコンで部屋を冷やして。"))
        } else if a.temp > 26 {
            out.append(Notice(.watch, "室温 \(Fmt.c(a.temp))・高め", "目安は 18〜26℃。ケージを直射日光や家電から離しましょう。"))
        } else if a.temp < 15 {
            out.append(Notice(.urgent, "室温 \(Fmt.c(a.temp))・寒すぎ", "体が冷えて食欲が落ちます。ペット用ヒーターと牧草の寝床で温めて。"))
        } else if a.temp < 18 {
            out.append(Notice(.watch, "室温 \(Fmt.c(a.temp))・低め", "目安は 18〜26℃。床からの冷えにも気をつけて。"))
        }
        if let h = a.humidity, h > 70 {
            out.append(Notice(.watch, "湿度 \(Fmt.num(h))%・高め", "湿気は皮膚病や牧草のカビのもと。除湿してケージをこまめに掃除しましょう。"))
        }
        return out
    }
}

/// その日のようす。直近2日を見る。
enum Watch {
    static func notices(_ all: [Look], now: Date) -> [Notice] {
        let recent = all.filter { Day.between($0.day, now) <= 2 }
        guard let l = recent.last else { return [] }
        var out: [Notice] = []
        if l.hay == Hay.none {
            out.append(Notice(.urgent, "牧草を食べない", "食べない時間が長いと胃腸が動かなくなります。半日食べないときは動物病院へ。"))
        } else if recent.filter({ $0.hay == .little }).count >= 2 {
            out.append(Notice(.watch, "牧草が少なめの日がつづく", "歯がのびて食べにくいのかも。牧草の種類を変えたときは、少しずつ混ぜて。"))
        }
        if l.mouth == .drool {
            out.append(Notice(.urgent, "よだれ・口のまわりがぬれている", "奥歯がのびて舌やほおに当たる「不正咬合」のサインのことがあります。早めに動物病院へ。"))
        } else if l.mouth == .spill {
            out.append(Notice(.watch, "食べこぼしが多い", "歯の長さや噛み合わせに変化があるかも。体重の変化も見てあげて。"))
        }
        if l.gait == .sore {
            out.append(Notice(.urgent, "足をかばう・関節がはれている", "ビタミンC不足（壊血病）でも関節が痛みます。けがのこともあるので動物病院へ。"))
        } else if recent.filter({ $0.gait == .still }).count >= 2 {
            out.append(Notice(.watch, "じっとしている日がつづく", "いつもの「プイプイ」がなく動かないのは、体調不良のサインのことがあります。"))
        }
        if l.skin == .itchy {
            out.append(Notice(.watch, "体をかゆがっている", "ダニ（疥癬）やカビの皮膚病のことがあります。ひどいかゆみは早めの受診を。"))
        } else if l.skin == .bald {
            out.append(Notice(.watch, "毛が抜けているところがある", "皮膚病やストレス、ビタミンC不足でも毛並みがあれます。"))
        }
        return out
    }
}

enum Fmt {
    static func num(_ v: Double) -> String { v.formatted(.number.precision(.fractionLength(0...1))) }
    static func mg(_ v: Double) -> String { "\(Int(v.rounded()))mg" }
    static func g(_ v: Double) -> String { "\(num(v))g" }
    static func c(_ v: Double) -> String { "\(num(v))℃" }
    static func pct(_ v: Double) -> String { "\(Int(v.rounded()))%" }

    /// 全角の数字も受け付ける。
    static func read(_ s: String) -> Double? {
        let half = s.applyingTransform(.fullwidthToHalfwidth, reverse: false) ?? s
        return Double(half.trimmingCharacters(in: .whitespaces))
    }

    static func date(_ d: Date) -> String { d.formatted(.dateTime.month().day().weekday(.short)) }
    static func time(_ d: Date) -> String { d.formatted(.dateTime.hour(.twoDigits(amPM: .omitted)).minute(.twoDigits)) }

    static func since(_ d: Date, now: Date = Date()) -> String {
        switch Day.between(d, now) {
        case 0: "きょう"
        case 1: "きのう"
        case let n: "\(n)日前"
        }
    }
}

/// 1匹ぶんの気づき（強い順・同じ強さは書いた順）。
enum Digest {
    static func notices(_ c: Cavy, pelletOpened: Date?, now: Date) -> [Notice] {
        let all = Watch.notices(c.days, now: now)
            + Vita.notices(c.doses, need: c.need, pelletOpened: pelletOpened, now: now)
            + Heft.notices(c.grams, now: now)
            + Room.notices(c.airs, now: now)
        return all.enumerated().sorted {
            $0.element.weight != $1.element.weight ? $0.element.weight > $1.element.weight : $0.offset < $1.offset
        }.map(\.element)
    }
}
