import Foundation

/// 体重の判定。ハリネズミは小さいので、数十 g の差が大きい。
enum Weight {
    /// 直近の体重と、7〜14日前の平均とをくらべる。
    static func weekChange(_ points: [GramPoint], now: Date = Date()) -> (from: Double, to: Double, ratio: Double)? {
        let cal = Calendar.current
        guard let last = points.max(by: { $0.on < $1.on }),
              let lo = cal.date(byAdding: .day, value: -14, to: last.on),
              let hi = cal.date(byAdding: .day, value: -6, to: last.on) else { return nil }
        let base = points.filter { $0.on >= lo && $0.on <= hi }.map(\.g)
        guard !base.isEmpty else { return nil }
        let avg = base.reduce(0, +) / Double(base.count)
        return (avg, last.g, (last.g - avg) / avg)
    }

    /// 30日前（25〜35日前）とくらべた増え方。
    static func monthGain(_ points: [GramPoint]) -> Double? {
        let cal = Calendar.current
        guard let last = points.max(by: { $0.on < $1.on }),
              let lo = cal.date(byAdding: .day, value: -35, to: last.on),
              let hi = cal.date(byAdding: .day, value: -25, to: last.on) else { return nil }
        let base = points.filter { $0.on >= lo && $0.on <= hi }.map(\.g)
        guard !base.isEmpty else { return nil }
        let avg = base.reduce(0, +) / Double(base.count)
        return (last.g - avg) / avg
    }

    static func notices(_ points: [GramPoint], months: Int?, now: Date = Date()) -> [Notice] {
        guard let last = points.max(by: { $0.on < $1.on }) else {
            return [Notice(level: .hint, headline: "体重をはかりましょう", detail: "キッチンスケールで週2〜3回。少しずつ減っていくのは、病気のいちばん早いサインです。")]
        }
        var out: [Notice] = []
        if let w = weekChange(points) {
            if w.ratio <= -0.1 {
                out.append(Notice(level: .urgent, headline: "1週間で\(Fmt.g(w.from - w.to))減った（\(pct(w.ratio))）", detail: "1割以上の減り方です。食べた量・うんちと合わせて、動物病院で診てもらいましょう。"))
            } else if w.ratio <= -0.05 {
                out.append(Notice(level: .caution, headline: "1週間で\(Fmt.g(w.from - w.to))減った（\(pct(w.ratio))）", detail: "温度が低くないか、食べる量が落ちていないかを見て。減り続けるなら病院へ。"))
            }
        }
        let grown = (months ?? 24) >= 12
        if grown, let gain = monthGain(points), gain >= 0.1 {
            out.append(Notice(level: .hint, headline: "1か月で\(pct(gain))増えた", detail: "大人のハリネズミは太りやすく、脂肪肝の心配も。ミルワームなどのおやつを少し控えてみましょう。"))
        }
        let days = Calendar.current.dateComponents([.day], from: last.on, to: now).day ?? 0
        if days >= 7 {
            out.append(Notice(level: .hint, headline: "最後にはかってから\(days)日", detail: "週2〜3回はかると、変化に早く気づけます。"))
        }
        return out
    }

    static func pct(_ r: Double) -> String {
        let v = Int((r * 100).rounded())
        return v > 0 ? "+\(v)%" : "\(v)%"
    }
}
