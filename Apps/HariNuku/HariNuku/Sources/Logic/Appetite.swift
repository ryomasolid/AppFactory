import Foundation

/// ゆうべの食べた量・うんち・歩き方の判定。
enum Appetite {
    /// ふだん＝その夜より前の7晩のうち、記録のある晩（3晩以上）の平均。
    static func usual(_ nights: [NightFact], before night: Date) -> Double? {
        let start = Calendar.current.date(byAdding: .day, value: -7, to: night)!
        let xs = nights.filter { $0.night >= start && $0.night < night }.map(\.ate)
        guard xs.count >= 3 else { return nil }
        return xs.reduce(0, +) / Double(xs.count)
    }

    static func notices(_ nights: [NightFact], now: Date = Date()) -> [Notice] {
        let sorted = nights.sorted { $0.night < $1.night }
        guard let last = sorted.last else { return [] }
        let cal = Calendar.current
        // おととい以前の晩しかなければ、古い記録で注意を出さない。
        guard let age = cal.dateComponents([.day], from: last.night, to: cal.startOfDay(for: now)).day, age <= 1 else { return [] }

        var out: [Notice] = []
        if last.wobbly {
            out.append(Notice(level: .urgent, headline: "ふらつきがある", detail: "まっすぐ歩けない・よろける・立てないのは、ふらつき症候群（WHS）や擬似冬眠のあとなど、病院で診てもらいたいサインです。動画を撮って受診を。"))
        }
        if last.chilly {
            out.append(Notice(level: .urgent, headline: "体がつめたい・動かない", detail: "擬似冬眠かもしれません。部屋ごと温め、手のひらやタオルでゆっくり温めながら、すぐ動物病院へ連絡を。急に熱いもので温めないで。"))
        }

        let prior = sorted.dropLast()
        if let base = usual(Array(prior), before: last.night), base > 0 {
            let ratio = last.ate / base
            let prev = prior.last
            let prevLow = prev.map { p in usual(Array(prior.dropLast()), before: p.night).map { p.ate / $0 < 0.3 } ?? false } ?? false
            if ratio < 0.3, prevLow {
                out.append(Notice(level: .urgent, headline: "2晩つづけて ほとんど食べていない", detail: "ふだん \(Fmt.g(base)) のところ、ゆうべは \(Fmt.g(last.ate))。ハリネズミは食べないと急に弱ります。動物病院へ相談を。"))
            } else if ratio < 0.5 {
                out.append(Notice(level: .caution, headline: "ゆうべは食べる量が半分以下", detail: "ふだん \(Fmt.g(base)) のところ \(Fmt.g(last.ate))。寒さ・ストレス・歯や口のトラブルがないか見てみましょう。今夜も少なければ病院へ。"))
            }
        }

        switch last.poop {
        case .none:
            let twice = prior.last.map { $0.poop == .none && cal.dateComponents([.day], from: $0.night, to: last.night).day == 1 } ?? false
            out.append(twice
                ? Notice(level: .urgent, headline: "2晩うんちが出ていない", detail: "便秘や腸のつまり、食欲が落ちているおそれがあります。動物病院へ。")
                : Notice(level: .hint, headline: "ゆうべはうんちが出ていない", detail: "今夜も出なければ注意。水をしっかり飲めているかも見てみましょう。"))
        case .green:
            let streak = prior.suffix(1).contains { $0.poop == .green }
            out.append(Notice(level: streak ? .caution : .hint, headline: streak ? "緑のうんちが続いている" : "緑っぽいうんち", detail: "フードを変えた・ストレスでも出ますが、続くときは感染症のこともあります。続けば病院へ。"))
        case .loose:
            out.append(Notice(level: .caution, headline: "ゆるいうんち", detail: "フードや虫の量を変えていないか、温度が低くないかを見て。2日続く・血がまじるときは病院へ。"))
        case .normal:
            break
        }

        if last.quillsOut {
            out.append(Notice(level: .hint, headline: "針がたくさん抜けている", detail: "生後2〜6か月ごろの生えかわり（クイリング）ならふつうです。大人で地肌が見える・かゆがるときはダニのことがあるので病院へ。"))
        }
        if last.wheel == .none, sorted.suffix(3).count == 3, sorted.suffix(3).allSatisfy({ $0.wheel == .none }) {
            out.append(Notice(level: .hint, headline: "3晩 回し車を回していない", detail: "寒さ・体調・回し車の大きさや音を見直してみましょう。"))
        }
        return out
    }
}
