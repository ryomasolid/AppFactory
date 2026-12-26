import Foundation

/// 体重の記録をグラフの点にする。
enum WeightLine {
    struct Point: Equatable, Identifiable {
        var day: Date
        var kg: Double
        var id: Date { day }
    }

    /// 入力された文字を数にする。全角の数字・小数点のカンマも読む。体重としてありえない値は捨てる。
    static func number(_ text: String) -> Double? {
        let plain = text.applyingTransform(.fullwidthToHalfwidth, reverse: false) ?? text
        let trimmed = plain.trimmingCharacters(in: .whitespaces).replacingOccurrences(of: ",", with: ".")
        guard let kg = Double(trimmed), (10...400).contains(kg) else { return nil }
        return kg
    }

    /// 直近 `days` 日ぶん（きょうを含む）の点を古い順に。
    static func points(_ entries: [String: DayEntry], days: Int, today: Date, calendar: Calendar = .current) -> [Point] {
        let end = calendar.startOfDay(for: today)
        guard let start = calendar.date(byAdding: .day, value: 1 - days, to: end) else { return [] }
        return entries.compactMap { key, entry -> Point? in
            guard let kg = number(entry.weight), let day = DayKey.date(key, calendar: calendar),
                  day >= start, day <= end else { return nil }
            return Point(day: day, kg: kg)
        }
        .sorted { $0.day < $1.day }
    }

    /// 縦軸の範囲。変化が見えるよう上下に少しだけ余白をとる。
    static func range(_ points: [Point]) -> ClosedRange<Double> {
        let low = points.map(\.kg).min() ?? 50, high = points.map(\.kg).max() ?? 60
        let pad = max(0.5, (high - low) * 0.2)
        return (low - pad)...(high + pad)
    }
}
