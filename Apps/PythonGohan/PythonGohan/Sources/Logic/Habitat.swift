import Foundation

/// ケージの温度勾配と湿度。ホット側で消化し、クール側で休めるのがよい。
enum Habitat {
    static let hotRange = 30.0...33.0
    static let coolRange = 25.0...28.0
    static let humidRange = 50.0...70.0

    static func signs(_ airs: [AirReading], blue: Bool, now: Date = Date()) -> [Sign] {
        guard let a = airs.max(by: { $0.at < $1.at }) else {
            return [Sign(weight: .info, title: "ケージの温度を記録しましょう", body: "ホット側 30〜33℃・クール側 25〜28℃ が目安。温度が低いと消化できず、吐き戻しや拒食の原因になります。")]
        }
        var out: [Sign] = []
        if a.hot >= 36 {
            out.append(Sign(weight: .act, title: "ホット側が\(Num.c(a.hot))", body: "やけど・熱中症のおそれがあります。ヒーターの位置やサーモスタットを確認してください。"))
        } else if a.hot > hotRange.upperBound + 1 {
            out.append(Sign(weight: .watch, title: "ホット側が高め（\(Num.c(a.hot))）", body: "30〜33℃ が目安です。"))
        } else if a.hot < 28 {
            out.append(Sign(weight: .watch, title: "ホット側が低い（\(Num.c(a.hot))）", body: "温度が足りないと消化できず、吐き戻しや拒食につながります。"))
        }
        if a.cool >= 30 {
            out.append(Sign(weight: .watch, title: "クール側も\(Num.c(a.cool))", body: "暑いときに逃げる場所がありません。温度に差をつけましょう。"))
        } else if a.cool < 22 {
            out.append(Sign(weight: .watch, title: "クール側が\(Num.c(a.cool))", body: "冷えすぎです。部屋の暖房やケージの保温を見直しましょう。"))
        }
        if let h = a.humidity {
            if h < (blue ? 60 : 45) {
                out.append(Sign(weight: .watch, title: "湿度が\(Int(h))%", body: blue ? "脱皮前は 60〜70% に。水入れを大きくする・霧吹きをするのが手軽です。" : "乾きすぎると脱皮がうまくいきません。50〜70% が目安です。"))
            } else if h >= 85 {
                out.append(Sign(weight: .info, title: "湿度が\(Int(h))%", body: "高すぎる湿度が続くと、皮ふの病気の原因になります。風通しも見ておきましょう。"))
            }
        }
        if Days.between(a.at, now) >= 7 {
            out.append(Sign(weight: .info, title: "温度の記録から\(Days.between(a.at, now))日", body: "季節の変わり目は、ヒーターの効きが変わります。"))
        }
        return out
    }
}

/// 体重の流れ。
enum Mass {
    /// 30日前（20〜40日前）の平均とくらべた変化の割合。
    static func monthChange(_ ms: [MassPoint]) -> Double? {
        guard let last = ms.max(by: { $0.on < $1.on }) else { return nil }
        let base = ms.filter { (20...40).contains(Days.between($0.on, last.on)) }.map(\.g)
        guard !base.isEmpty else { return nil }
        let avg = base.reduce(0, +) / Double(base.count)
        return (last.g - avg) / avg
    }

    static func signs(_ ms: [MassPoint], fasting: Bool, now: Date = Date()) -> [Sign] {
        guard let last = ms.max(by: { $0.on < $1.on }) else {
            return [Sign(weight: .info, title: "体重をはかりましょう", body: "キッチンスケールで月に2回ほど。拒食のときに「どれだけ減ったか」がわかります。")]
        }
        let gap = Days.between(last.on, now)
        if fasting, gap >= 10 {
            return [Sign(weight: .info, title: "拒食中・体重は\(gap)日前が最後", body: "拒食のあいだは週に1回はかると安心です。")]
        }
        if !fasting, let c = monthChange(ms), c <= -0.1 {
            return [Sign(weight: .watch, title: "1か月で体重 \(Num.pct(c))", body: "食べているのに減るときは、寄生虫などの病気のことも。病院で相談しましょう。")]
        }
        return []
    }
}
