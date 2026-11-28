import Foundation

/// 換羽。文鳥はふつう年1〜2回、ひと月〜ひと月半ほど。
enum Moulting {
    static let longDays = 60

    static func openDays(_ spans: [MoultSpan], now: Date) -> Int? {
        guard let open = spans.last(where: { $0.until == nil }) else { return nil }
        return Days.between(open.from, now) + 1
    }

    /// 終わった換羽の長さの平均（日）。
    static func usualLength(_ spans: [MoultSpan]) -> Int? {
        let done = spans.compactMap { s in s.until.map { Days.between(s.from, $0) + 1 } }
        guard !done.isEmpty else { return nil }
        return Int((Double(done.reduce(0, +)) / Double(done.count)).rounded())
    }

    static func notices(_ spans: [MoultSpan], laying: Bool, now: Date) -> [Notice] {
        guard let d = openDays(spans, now: now) else { return [] }
        var out: [Notice] = []
        if d > longDays {
            out.append(Notice(.watch, "換羽\(d)日目・長め", "2か月をこえる換羽は、栄養や体調を一度見直しましょう。", "eye.fill"))
        } else {
            out.append(Notice(.info, "換羽\(d)日目", "羽をつくる時期。たんぱく質と保温を。発情はおさまりやすい時期です。", "leaf"))
        }
        if laying {
            out.append(Notice(.watch, "換羽中に産卵", "換羽と産卵が重なると体の負担が大きくなります。明るい時間を短くして休ませて。", "eye.fill"))
        }
        return out
    }
}

/// 体重。最新を、その前30日の記録の真ん中の値（ふだん）とくらべる。
enum Mass {
    static let watchDrop = -0.06
    static let urgentDrop = -0.10

    struct Read: Equatable {
        var latest: GramPoint
        var usual: Double?
        var ratio: Double? { usual.map { (latest.g - $0) / $0 } }
    }

    static func read(_ points: [GramPoint]) -> Read? {
        guard let latest = points.max(by: { $0.at < $1.at }) else { return nil }
        let from = Days.add(-30, to: latest.at)
        let before = points.filter { $0.at < latest.at && $0.at >= from }.map(\.g).sorted()
        guard !before.isEmpty else { return Read(latest: latest, usual: nil) }
        let mid = before.count / 2
        let usual = before.count % 2 == 1 ? before[mid] : (before[mid - 1] + before[mid]) / 2
        return Read(latest: latest, usual: usual)
    }

    static func notices(_ points: [GramPoint], female: Bool, heat: Heat.Level, now: Date) -> [Notice] {
        guard let r = read(points), let ratio = r.ratio, Days.between(r.latest.at, now) <= 7 else { return [] }
        if ratio <= urgentDrop {
            return [Notice(.urgent, "体重が\(Grams.pct(ratio))", "ふだんの\(Grams.text(r.usual!))から1割以上減っています。小鳥は具合の悪さをかくすので、早めに病院へ。", "exclamationmark.triangle.fill")]
        }
        if ratio <= watchDrop {
            return [Notice(.watch, "体重が\(Grams.pct(ratio))", "ふだんの\(Grams.text(r.usual!))より減っています。ごはんの減り・フン・ふくらみを見てあげて。", "eye.fill")]
        }
        if female, ratio >= 0.08, heat >= .mild {
            return [Notice(.info, "体重が\(Grams.pct(ratio))", "産卵の前は卵の重さで体重がふえます。大きなフンが出たら、産卵が近いサインです。", "info.circle.fill")]
        }
        return []
    }
}

enum Grams {
    static func text(_ g: Double) -> String { "\(g.formatted(.number.precision(.fractionLength(1))))g" }

    static func pct(_ r: Double) -> String {
        let v = Int((r * 100).rounded())
        return v > 0 ? "+\(v)%" : "\(v)%"
    }

    static func parse(_ s: String) -> Double? {
        let half = s.applyingTransform(.fullwidthToHalfwidth, reverse: false) ?? s
        guard let v = Double(half.replacingOccurrences(of: "g", with: "").trimmingCharacters(in: .whitespaces)), v > 0, v < 200 else { return nil }
        return v
    }
}
