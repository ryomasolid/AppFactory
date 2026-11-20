import Foundation

/// 体重の変化から気づくこと。
enum WeightWatch {
    struct Point: Equatable {
        var on: Date
        var grams: Double
    }

    /// 前回からの差（g）。
    static func lastChange(_ points: [Point]) -> Double? {
        guard points.count >= 2 else { return nil }
        return points[points.count - 1].grams - points[points.count - 2].grams
    }

    /// 約1か月前とくらべた増減（%）。3週間以上前の記録で、いちばん新しいものとくらべる。
    static func monthChangePercent(_ points: [Point], calendar: Calendar = .current) -> Double? {
        guard let last = points.last,
              let limit = calendar.date(byAdding: .day, value: -21, to: last.on),
              let base = points.last(where: { $0.on <= limit }), base.grams > 0 else { return nil }
        return (last.grams - base.grams) / base.grams * 100
    }

    /// - Parameter points: 古い順。
    static func signals(_ points: [Point], breed: Breed, ageMonths: Int, calendar: Calendar = .current) -> [Signal] {
        guard let last = points.last else {
            return [Signal(level: .info, title: "体重をはかりましょう", detail: "週に1回、同じ時間にはかると変化に気づけます。")]
        }
        var out: [Signal] = []
        if let pct = monthChangePercent(points, calendar: calendar) {
            if pct <= -10 {
                out.append(Signal(level: .hurry, title: "1か月で\(Int((-pct).rounded()))%減った", detail: "急な体重減少は、歯や内臓の病気のサインかもしれません。動物病院へ。"))
            } else if pct <= -5 {
                out.append(Signal(level: .watch, title: "1か月で\(Int((-pct).rounded()))%減った", detail: "ペレットと牧草の食べぐあいを見てください。続けて減るなら病院へ。"))
            }
        }
        if out.isEmpty, points.count >= 2 {
            let prev = points[points.count - 2]
            if prev.grams > 0, (prev.grams - last.grams) / prev.grams >= 0.05 {
                out.append(Signal(level: .watch, title: "前回より大きく減った", detail: "はかり方の違いでなければ、数日以内にもう一度はかりましょう。"))
            }
        }
        if ageMonths >= 12, last.grams > breed.adultGrams.upperBound * 1.2 {
            out.append(Signal(level: .info, title: "\(breed.label)としては重め", detail: "ペレットやおやつが多くないか見直してみましょう。"))
        }
        return out
    }
}
