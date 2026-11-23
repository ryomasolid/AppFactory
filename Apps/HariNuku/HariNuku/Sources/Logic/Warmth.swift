import Foundation

/// 室温の判定。ハリネズミは 20℃を下回ると擬似冬眠（体温が下がって動けなくなる）に入りやすく、
/// 32℃をこえると熱中症のおそれがある。
enum Warmth {
    static let torporLine = 20.0
    static let heatLine = 32.0
    /// これより前の記録しかなければ「はかりましょう」。
    static let staleHours = 12.0

    static func notices(_ temps: [TempPoint], comfort: Comfort, now: Date = Date()) -> [Notice] {
        guard let last = temps.max(by: { $0.at < $1.at }) else {
            return [Notice(level: .hint, headline: "ケージの温度をはかりましょう", detail: "温度計の数字を記録すると、寒すぎ・暑すぎを知らせます。ケージの中、床に近いところではかるのがおすすめです。")]
        }
        var out: [Notice] = []
        let t = Fmt.c(last.c)
        switch comfort.band(last.c) {
        case .torpor:
            out.append(Notice(level: .urgent, headline: "\(t)：擬似冬眠のおそれ", detail: "すぐにヒーターやエアコンで部屋ごと温めてください。体が冷たく丸まって動かないときは、手やタオルでゆっくり温めながら動物病院へ連絡を。"))
        case .cool:
            out.append(Notice(level: .caution, headline: "\(t)：温度が低め", detail: "\(Fmt.c(comfort.low))より下です。ヒーターの位置や、ケージに毛布をかけるなどで温めましょう。夜と明け方は特に下がります。"))
        case .heat:
            out.append(Notice(level: .urgent, headline: "\(t)：暑すぎ", detail: "熱中症のおそれがあります。エアコンで冷やし、直射日光の当たらない場所へ。ぐったりしているときは動物病院へ。"))
        case .warm:
            out.append(Notice(level: .caution, headline: "\(t)：温度が高め", detail: "\(Fmt.c(comfort.high))より上です。ヒーターを弱めるか、エアコンで少し下げましょう。"))
        case .good:
            break
        }

        // いまはちょうどよくても、この24時間に寒い時間があったら知らせる。
        let dayAgo = now.addingTimeInterval(-24 * 3600)
        let recent = temps.filter { $0.at >= dayAgo && $0.at < last.at }
        if comfort.band(last.c) == .good, let coldest = recent.min(by: { $0.c < $1.c }), coldest.c < comfort.low {
            out.append(Notice(level: coldest.c < torporLine ? .caution : .hint, headline: "\(hourText(coldest.at))に\(Fmt.c(coldest.c))まで下がっていました", detail: "夜中や明け方の冷えこみに気をつけて。サーモスタットつきのヒーターだと一定に保てます。"))
        }

        if let rh = last.rh, rh < 40 || rh > 70 {
            out.append(Notice(level: .hint, headline: rh < 40 ? "湿度 \(Int(rh))%：乾燥ぎみ" : "湿度 \(Int(rh))%：じめじめ", detail: rh < 40 ? "乾燥すると皮ふがかさつきやすくなります。加湿器などで 40〜60% くらいに。" : "床材が湿るとカビや皮ふトラブルのもと。換気や除湿で 40〜60% くらいに。"))
        }

        let hours = now.timeIntervalSince(last.at) / 3600
        if hours >= staleHours {
            out.append(Notice(level: .hint, headline: "最後にはかってから\(Fmt.ago(hours))", detail: "朝と夜の2回はかると、冷えこみに気づけます。"))
        }
        return out
    }

    /// 期間の最低・最高。
    static func range(_ temps: [TempPoint], from: Date, to: Date) -> (min: Double, max: Double)? {
        let xs = temps.filter { $0.at >= from && $0.at < to }.map(\.c)
        guard let lo = xs.min(), let hi = xs.max() else { return nil }
        return (lo, hi)
    }

    private static func hourText(_ d: Date) -> String {
        let cal = Calendar.current
        let h = cal.component(.hour, from: d)
        let prefix = cal.isDateInToday(d) ? "きょう" : "きのう"
        return "\(prefix)\(h)時"
    }
}
