import Foundation

/// 脱皮の周期。目が青く（白っぽく）にごってから、だいたい 7〜10日で皮がむける。
enum Molting {
    static let blueToShed = 9
    static let stuckAfter = 16

    enum Phase: Equatable {
        /// 目が青い。何日目か。
        case blue(day: Int, since: Date)
        /// ふだん。次の脱皮の目安（記録が足りなければ nil）。
        case clear(next: Date?, every: Int?)
    }

    /// 目が青くなって、まだ脱皮していない記録（最近のもの）。
    static func open(_ spans: [ShedSpan], now: Date = Date()) -> ShedSpan? {
        guard let last = spans.max(by: { $0.start < $1.start }), last.shedOn == nil, let b = last.blueOn else { return nil }
        return Days.between(b, now) <= 40 ? last : nil
    }

    /// 直近3回の脱皮の間隔の平均（日）。
    static func cycle(_ spans: [ShedSpan]) -> Int? {
        let days = spans.compactMap(\.shedOn).sorted()
        guard days.count >= 2 else { return nil }
        let gaps = zip(days, days.dropFirst()).map { Days.between($0, $1) }.filter { $0 > 7 }.suffix(3)
        guard !gaps.isEmpty else { return nil }
        return Int((Double(gaps.reduce(0, +)) / Double(gaps.count)).rounded())
    }

    static func phase(_ spans: [ShedSpan], now: Date = Date()) -> Phase {
        if let o = open(spans, now: now), let b = o.blueOn {
            return .blue(day: Days.between(b, now) + 1, since: b)
        }
        let every = cycle(spans)
        guard let every, let last = spans.compactMap(\.shedOn).max() else { return .clear(next: nil, every: every) }
        return .clear(next: Days.add(every, to: last), every: every)
    }

    static func signs(_ spans: [ShedSpan], now: Date = Date()) -> [Sign] {
        var out: [Sign] = []
        if case .blue(let day, _) = phase(spans, now: now) {
            if day > stuckAfter {
                out.append(Sign(weight: .watch, title: "目が青くなって\(day)日", body: "なかなかむけません。湿度を 70% くらいに上げ、湿らせた水ゴケのシェルターを入れてみましょう。"))
            } else {
                out.append(Sign(weight: .info, title: "脱皮前（目が青い \(day)日目）", body: "目がよく見えず、神経質になる時期です。ごはんは脱皮が終わってから。湿度は 60〜70% に。"))
            }
        }
        let done = spans.filter { $0.shedOn != nil }.sorted { $0.shedOn! < $1.shedOn! }
        if let last = done.last, let q = last.quality, q != .whole, Days.between(last.shedOn!, now) <= 14 {
            let twice = done.suffix(2).count == 2 && done.suffix(2).allSatisfy { $0.quality != nil && $0.quality != .whole }
            if q == .eyecaps {
                out.append(Sign(weight: .watch, title: "目に皮が残っている", body: "無理にはがさず、ぬるま湯で湿らせた綿棒でそっと。取れないときは病院へ。"))
            }
            if twice {
                out.append(Sign(weight: .watch, title: "2回つづけて きれいにむけなかった", body: "ケージが乾いているかもしれません。脱皮前は湿度 60〜70% を目安に。"))
            } else if q == .pieces {
                out.append(Sign(weight: .info, title: "前回はちぎれてむけた", body: "残った皮がないか、しっぽの先まで見ておきましょう。"))
            }
        }
        return out
    }
}
